import logging
import secrets

from django.conf import settings
from django.contrib.auth.password_validation import validate_password as validate_password_strength
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import transaction
from django.http import HttpResponse, HttpResponseNotModified
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken

from apps.common.errors import KovoError
from apps.common.views import KovoView
from apps.devices import credentials as device_credentials
from apps.system.audit import audit
from . import photos
from .authentication import CSRF_HEADER
from .models import User, UserPhoto, UserRole, UserStatus
from .permissions import IsAdmin
from .reauth import check_password_limited
from .serializers import (
    CreateUserSerializer, RegisterSerializer, SelfUpdateSerializer, UpdateUserSerializer, UserSerializer,
)
from .sessions import (
    REFRESH_COOKIE, clear_auth_cookies, end_session, issue_session, session_is_idle, session_matches,
    session_response, set_access_cookie, touch_session,
)
from .terms import record_terms, terms_state

logger = logging.getLogger(__name__)

# Why an account that typed the right password still can't sign in.
_NOT_ACTIVE_CODES = {
    UserStatus.PENDING: 'account_pending',
    UserStatus.REJECTED: 'account_rejected',
    UserStatus.DISABLED: 'account_disabled',
    UserStatus.RESTORED: 'awaiting_approval',
}


def _check_new_password(password, user):
    if len(password) < 8:
        raise KovoError('password_too_short', 'Password too short', minimum=8)
    try:
        validate_password_strength(password, user=user)
    except DjangoValidationError as exc:
        raise KovoError('password_too_weak', ' '.join(exc.messages), reasons=list(exc.messages))


class LoginView(KovoView):
    """Signs in. Send `terms_version` once the person has accepted the terms
    on the first screen; it's recorded with the sign-in. An enrolled device
    also sends its credential (X-Kovo-Device): the session is then tied to
    it, and a revoked device is refused before anything else."""

    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'login'
    terms_exempt = True

    def post(self, request):
        email = str(request.data.get('email') or '').strip().lower()
        password = str(request.data.get('password') or '')
        if not email or not password:
            raise KovoError('credentials_missing', 'email and password are required')
        device = device_credentials.device_from_request(request)
        user = User.objects.filter(email__iexact=email).exclude(status=UserStatus.DELETED).first()
        # A restored or new account has no password yet: send its owner to
        # "choose a password" instead of "invalid credentials" forever.
        if user is not None and user.status == UserStatus.TO_RESTORE:
            raise KovoError('new_password_required', 'Choose a new password first', status=403)
        if user is None:
            User().set_password(password)  # takes as long as a real check
            raise KovoError('invalid_credentials', 'Invalid credentials', status=401)
        if not user.check_password(password):
            raise KovoError('invalid_credentials', 'Invalid credentials', status=401)
        if user.status != UserStatus.ACTIVE:
            raise KovoError(_NOT_ACTIVE_CODES.get(user.status, 'account_not_active'), 'Account not active',
                            status=403, account_status=user.status)
        with transaction.atomic():
            record_terms(user, request.data.get('terms_version'), request)
            refresh = issue_session(user, device.pk if device else '')
        if device:
            device_credentials.seen(device.pk)
        return session_response(request, refresh, {'user': UserSerializer(user).data, 'terms': terms_state(user)})


class LogoutView(KovoView):
    terms_exempt = True

    def post(self, request):
        end_session(request.user)
        response = Response({'detail': 'Logged out', 'code': 'logged_out'})
        clear_auth_cookies(response)
        return response


class TokenRefreshView(KovoView):
    """A new access token for the same session (the app calls it before the
    old one expires). Refused once the session has ended."""

    permission_classes = [AllowAny]
    authentication_classes = []
    terms_exempt = True

    def post(self, request):
        from_cookie = 'refresh' not in request.data
        raw = request.COOKIES.get(REFRESH_COOKIE) if from_cookie else request.data.get('refresh')
        if not raw:
            raise KovoError('session_invalid', 'Session is no longer active', status=401)
        if from_cookie and request.headers.get(CSRF_HEADER) != '1':
            raise KovoError('csrf_header_missing', f'{CSRF_HEADER} header missing', status=403)
        try:
            refresh = RefreshToken(str(raw))
        except TokenError:
            raise KovoError('session_invalid', 'Session is no longer active', status=401)
        user = User.objects.filter(pk=refresh.get('user_id')).first()
        now = timezone.now()
        if user is None or not user.is_active or not session_matches(user, refresh):
            raise KovoError('session_invalid', 'Session is no longer active', status=401)
        if session_is_idle(user, now):
            end_session(user)
            raise KovoError('session_expired', 'Session expired through inactivity', status=401)
        touch_session(user, now)
        device_credentials.seen(refresh.get('dev'))
        access = refresh.access_token
        if from_cookie:
            response = Response({'detail': 'Refreshed', 'code': 'refreshed'})
            set_access_cookie(response, access)
            return response
        return Response({'access': str(access)})


class RegisterView(KovoView):
    """"Request an account" from the login screen: creates a pending account
    an admin approves. The terms must have been accepted first."""

    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'register'
    terms_exempt = True

    def post(self, request):
        if request.data.get('terms_version') != settings.KOVO_TERMS_VERSION:
            raise KovoError('terms_not_accepted', 'Accept the current terms first',
                            terms_version=settings.KOVO_TERMS_VERSION)
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        with transaction.atomic():
            user = serializer.save()
            record_terms(user, settings.KOVO_TERMS_VERSION, request)
        return Response(
            {'detail': 'Account requested', 'code': 'account_requested', 'account_status': user.status},
            status=status.HTTP_201_CREATED,
        )


class RestorePasswordView(KovoView):
    """The owner of an account without a password chooses one. The account
    then waits (restored) until an admin confirms it's really them. First
    come, then locked: nobody can replace that choice before the admin
    decides, so an impostor can't overwrite the real person's password."""

    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'login'
    terms_exempt = True

    def post(self, request):
        email = str(request.data.get('email') or '').strip()
        password = str(request.data.get('password') or '')
        with transaction.atomic():
            user = (
                User.objects.select_for_update().filter(email__iexact=email)
                .exclude(status=UserStatus.DELETED).first()
            ) if email else None
            if user is not None and user.status == UserStatus.RESTORED:
                raise KovoError('awaiting_approval', 'Already waiting for approval', status=409)
            if user is None or user.status != UserStatus.TO_RESTORE:
                raise KovoError('no_password_expected', 'No account waiting for a new password')
            _check_new_password(password, user)
            user.set_password(password)
            user.status = UserStatus.RESTORED
            user.password_set_at = timezone.now()
            user.save(update_fields=['password', 'status', 'password_set_at'])
            record_terms(user, request.data.get('terms_version'), request)
        logger.info('New password chosen for account %s', user.pk)
        return Response({'detail': 'Waiting for approval', 'code': 'awaiting_approval', 'account_status': user.status})


class MeView(KovoView):
    terms_exempt = True

    def get(self, request):
        return Response({'user': UserSerializer(request.user).data, 'terms': terms_state(request.user)})

    def patch(self, request):
        if request.user.terms_version != settings.KOVO_TERMS_VERSION:
            raise KovoError('terms_not_accepted', 'Terms not accepted', status=403)
        serializer = SelfUpdateSerializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response({'user': UserSerializer(request.user).data, 'terms': terms_state(request.user)})


class TermsView(KovoView):
    """Accepts the current terms + privacy notice for the signed-in person."""

    terms_exempt = True

    def post(self, request):
        version = request.data.get('version')
        if version != settings.KOVO_TERMS_VERSION:
            raise KovoError('terms_version_mismatch', 'These are not the current terms',
                            terms_version=settings.KOVO_TERMS_VERSION)
        record_terms(request.user, version, request)
        return Response({'terms': terms_state(request.user)})


class ChangePasswordView(KovoView):
    def post(self, request):
        current = str(request.data.get('current_password') or '')
        new = str(request.data.get('new_password') or '')
        if not current or not new:
            raise KovoError('field_required', 'current_password and new_password are required')
        # A stolen session mustn't be able to guess the password without limit.
        if not check_password_limited(request.user, current):
            logger.warning('Password change refused for user %s: wrong password', request.user.pk)
            raise KovoError('current_password_incorrect', 'Current password incorrect')
        _check_new_password(new, request.user)
        request.user.set_password(new)
        request.user.password_set_at = timezone.now()
        request.user.save(update_fields=['password', 'password_set_at'])
        # A new session, on the same device: tokens made with the old password
        # stop working.
        refresh = issue_session(request.user, request.user.session_device_id)
        return session_response(request, refresh, {'detail': 'Password updated', 'code': 'password_updated'})


def _photo_response(request, user):
    photo = UserPhoto.objects.filter(user=user).first()
    if photo is None:
        raise KovoError('not_found', 'No photo', status=404)
    etag = f'"{user.photo_etag}"'
    if request.headers.get('If-None-Match') == etag:
        return HttpResponseNotModified()
    response = HttpResponse(bytes(photo.data), content_type=photo.content_type)
    response['ETag'] = etag
    response['Cache-Control'] = 'private, max-age=86400'
    # Shown as a picture, never run as a page.
    response['Content-Security-Policy'] = "default-src 'none'; sandbox"
    response['Content-Disposition'] = 'inline'
    return response


class MyPhotoView(KovoView):
    def get(self, request):
        return _photo_response(request, request.user)

    def put(self, request):
        data, content_type, width, height = photos.from_data_url(request.data.get('image'))
        with transaction.atomic():
            UserPhoto.objects.update_or_create(user=request.user, defaults={
                'content_type': content_type, 'data': data, 'width': width, 'height': height,
            })
            request.user.photo_etag = photos.etag_of(data)
            request.user.save(update_fields=['photo_etag'])
        return Response({'photo_etag': request.user.photo_etag})

    def delete(self, request):
        UserPhoto.objects.filter(user=request.user).delete()
        request.user.photo_etag = ''
        request.user.save(update_fields=['photo_etag'])
        return Response(status=status.HTTP_204_NO_CONTENT)


class UserPhotoView(KovoView):
    """Someone's avatar: for themselves and for admins."""

    def get(self, request, pk):
        if request.user.pk != pk and request.user.role != UserRole.ADMIN:
            raise KovoError('admin_only', 'Reserved to administrators', status=403)
        return _photo_response(request, _get_account(pk))

    def delete(self, request, pk):
        if request.user.role != UserRole.ADMIN:
            raise KovoError('admin_only', 'Reserved to administrators', status=403)
        user = _get_account(pk)
        UserPhoto.objects.filter(user=user).delete()
        user.photo_etag = ''
        user.save(update_fields=['photo_etag'])
        audit(request.user, 'account.photo_removed', user)
        return Response(status=status.HTTP_204_NO_CONTENT)


def _get_account(pk):
    user = User.objects.filter(pk=pk).exclude(status=UserStatus.DELETED).first()
    if user is None:
        raise KovoError('not_found', 'User does not exist', status=404)
    return user


def _other_active_admin_exists(user):
    return User.objects.filter(role=UserRole.ADMIN, status=UserStatus.ACTIVE).exclude(pk=user.pk).exists()


def _protect_admins(request, user, loses_access, loses_admin):
    """Nobody demotes, disables or deletes themselves, or the last admin:
    that would lock everyone out of account management for good."""
    if user.role != UserRole.ADMIN or not (loses_access or loses_admin):
        return
    if user.pk == request.user.pk:
        raise KovoError('self_protected', 'You cannot demote, disable or delete your own account')
    if not _other_active_admin_exists(user):
        raise KovoError('last_admin', 'At least one active administrator is required')


# Which status an admin may move an account to, from which statuses, and how
# the audit log names it.
_TRANSITIONS = {
    UserStatus.ACTIVE: {
        UserStatus.PENDING: 'account.approved',
        UserStatus.RESTORED: 'account.restore_confirmed',
        UserStatus.DISABLED: 'account.reactivated',
    },
    UserStatus.REJECTED: {UserStatus.PENDING: 'account.rejected'},
    UserStatus.DISABLED: {UserStatus.ACTIVE: 'account.disabled'},
    UserStatus.TO_RESTORE: {
        UserStatus.PENDING: 'account.new_password_requested',
        UserStatus.ACTIVE: 'account.new_password_requested',
        UserStatus.REJECTED: 'account.new_password_requested',
        UserStatus.DISABLED: 'account.new_password_requested',
        UserStatus.RESTORED: 'account.restore_refused',
    },
}


class UserListCreateView(KovoView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        users = User.objects.all().order_by('name', 'id')
        if request.query_params.get('include_deleted') != '1':
            users = users.exclude(status=UserStatus.DELETED)
        return Response(UserSerializer(users, many=True).data)

    def post(self, request):
        serializer = CreateUserSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        with transaction.atomic():
            user = serializer.save()
            audit(request.user, 'account.created', user, role=user.role)
        return Response(UserSerializer(user).data, status=status.HTTP_201_CREATED)


class UserDetailView(KovoView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request, pk):
        return Response(UserSerializer(_get_account(pk)).data)

    def patch(self, request, pk):
        if 'password' in request.data:
            raise KovoError('password_not_settable', 'Each person chooses their own password')
        user = _get_account(pk)
        serializer = UpdateUserSerializer(user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        changes = serializer.validated_data
        old_status, new_status = user.status, changes.get('status', user.status)
        old_role, new_role = user.role, changes.get('role', user.role)
        old_permissions = list(user.permissions or [])

        status_action = None
        if new_status != old_status:
            status_action = _TRANSITIONS.get(new_status, {}).get(old_status)
            if status_action is None:
                raise KovoError('status_transition_invalid', f'Cannot go from {old_status} to {new_status}',
                                from_status=old_status, to_status=new_status)
            if new_status == UserStatus.ACTIVE and not user.has_usable_password():
                raise KovoError('no_password_yet', 'This account has no password yet')
        loses_access = old_status == UserStatus.ACTIVE and new_status != UserStatus.ACTIVE
        _protect_admins(request, user, loses_access, old_role == UserRole.ADMIN and new_role != UserRole.ADMIN)

        with transaction.atomic():
            serializer.save()
            if new_status == UserStatus.TO_RESTORE and old_status != UserStatus.TO_RESTORE:
                user.set_unusable_password()
                user.password_set_at = None
                user.save(update_fields=['password', 'password_set_at'])
            if new_status != UserStatus.ACTIVE:
                end_session(user)
            if status_action:
                audit(request.user, status_action, user, from_status=old_status, to_status=new_status)
            if new_role != old_role:
                end_session(user)  # the role is inside the tokens
                audit(request.user, 'account.role_changed', user, from_role=old_role, to_role=new_role)
            if 'permissions' in changes and changes['permissions'] != old_permissions:
                audit(request.user, 'account.rights_changed', user,
                      from_rights=old_permissions, to_rights=changes['permissions'])
            profile = [f for f in ('name', 'email') if f in changes]
            if profile:
                audit(request.user, 'account.profile_changed', user, fields=profile)
        return Response(UserSerializer(user).data)

    def delete(self, request, pk):
        user = _get_account(pk)
        if user.pk == request.user.pk:
            raise KovoError('self_protected', 'You cannot delete your own account')
        _protect_admins(request, user, loses_access=True, loses_admin=True)
        with transaction.atomic():
            retire_account(user)
            audit(request.user, 'account.deleted', user)
        return Response(status=status.HTTP_204_NO_CONTENT)


def retire_account(user):
    """Deleting an account: it can never sign in again and its e-mail is freed
    at once, but its name stays in the history until the restaurant's
    retention period passes (scheduled jobs anonymize it then)."""
    user.status = UserStatus.DELETED
    user.deleted_at = timezone.now()
    user.email = f'deleted-{user.pk}-{secrets.token_hex(4)}@deleted.invalid'
    user.set_unusable_password()
    user.permissions = []
    user.photo_etag = ''
    user.active_session_id = None
    user.session_started_at = None
    user.session_last_seen = None
    user.save()
    UserPhoto.objects.filter(user=user).delete()