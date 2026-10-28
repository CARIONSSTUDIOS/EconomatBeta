import logging
import uuid

from django.contrib.auth.password_validation import validate_password as validate_password_strength
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db.models import ProtectedError
from django.utils import timezone
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework.throttling import ScopedRateThrottle
from rest_framework_simplejwt.tokens import RefreshToken

from .models import User, UserStatus, UserRole
from .serializers import (
    LoginSerializer,
    UserSerializer,
    CreateUserSerializer,
    UpdateUserSerializer,
    SelfUpdateSerializer,
)
from apps.permissions import IsAdmin

logger = logging.getLogger(__name__)


def _issue_session_tokens(user):
    """Mint a fresh single-session id + JWT pair bound to it (sid claim)."""
    now = timezone.now()
    session_id = uuid.uuid4()
    user.active_session_id = session_id
    user.session_started_at = now
    user.session_last_seen = now
    user.save(update_fields=['active_session_id', 'session_started_at', 'session_last_seen'])

    refresh = RefreshToken.for_user(user)
    # Claims copied onto the access token (role for the frontend; sid binds
    # the token to this single session — see SessionJWTAuthentication).
    refresh['role'] = user.role
    refresh['sid'] = str(session_id)
    return refresh


class LoginView(APIView):
    permission_classes = [AllowAny]
    # WHEN/WHY: no throttling meant unlimited credential guessing. Scoped rates
    # live in settings.REST_FRAMEWORK['DEFAULT_THROTTLE_RATES'].
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'login'

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        # WHEN/WHY: emails are stored lowercased (registration normalizes them)
        # but login used an exact-match get(), so typing John@X.com for a stored
        # john@x.com returned 401. Case-insensitive lookup fixes both fresh and
        # legacy mixed-case rows; order_by('id').first() keeps it deterministic
        # if historic duplicates differing only in case exist.
        user = (
            User.objects
            .filter(email__iexact=serializer.validated_data['email'])
            .order_by('id')
            .first()
        )
        if user is None or not user.check_password(serializer.validated_data['password']):
            return Response({'detail': 'Invalid credentials'}, status=status.HTTP_401_UNAUTHORIZED)

        # WHEN/WHY: the original only checked is_active. With the new account
        # workflow we also reject non-active statuses and return the status code
        # so the frontend can show the right message (pending/rejected/disabled).
        if user.status != UserStatus.ACTIVE or not user.is_active:
            return Response(
                {'detail': 'Account not active', 'status': user.status},
                status=status.HTTP_403_FORBIDDEN,
            )

        # WHEN/WHY: single active session, takeover semantics. The newest login
        # always wins: we mint a fresh session id and overwrite any existing one,
        # so the previous session's token (whose `sid` no longer matches) is
        # invalidated on its next request (see SessionJWTAuthentication). This
        # guarantees a user can always log in again — a closed browser or a
        # killed server can no longer lock the account out. Idle sessions also
        # free themselves after SESSION_IDLE_TIMEOUT.
        refresh = _issue_session_tokens(user)

        return Response({
            'access': str(refresh.access_token),
            'refresh': str(refresh),
            'user': UserSerializer(user).data,
        })


class UserListCreateView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        """List all users (Admin only)"""
        users = User.objects.all().order_by('name')
        return Response(UserSerializer(users, many=True).data)

    def post(self, request):
        """Create a user (Admin only)"""
        serializer = CreateUserSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response(UserSerializer(user).data, status=status.HTTP_201_CREATED)


def _end_session(user):
    """Invalidate the user's live session: their current token stops working."""
    user.active_session_id = None
    user.session_started_at = None
    user.session_last_seen = None
    user.save(update_fields=['active_session_id', 'session_started_at', 'session_last_seen'])


def _is_false(value):
    return value in (False, 'false', 'False', 0, '0')


class UserDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def patch(self, request, pk):
        try:
            user = User.objects.get(pk=pk)
        except User.DoesNotExist:
            return Response({'detail': 'User does not exist'}, status=status.HTTP_404_NOT_FOUND)

        data = request.data
        loses_access = (
            ('status' in data and data['status'] != UserStatus.ACTIVE)
            or ('is_active' in data and _is_false(data['is_active']))
        )
        loses_admin = 'role' in data and data['role'] != UserRole.ADMIN

        # WHEN/WHY: nothing stopped an admin from demoting or disabling
        # themselves, or the last remaining admin, which locks everybody out of
        # user management for good.
        if user.role == UserRole.ADMIN and (loses_access or loses_admin):
            if user.pk == request.user.pk:
                return Response(
                    {'detail': 'You cannot demote or disable your own account'},
                    status=status.HTTP_400_BAD_REQUEST,
                )
            other_admins = (
                User.objects
                .filter(role=UserRole.ADMIN, status=UserStatus.ACTIVE, is_active=True)
                .exclude(pk=user.pk)
            )
            if not other_admins.exists():
                return Response(
                    {'detail': 'At least one active administrator is required'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        serializer = UpdateUserSerializer(user, data=data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()

        # WHEN/WHY: disabling/refusing an account only changed `status`; the
        # token check (SessionJWTAuthentication) never looks at it, so a
        # disabled user kept working until their session expired. A new
        # password must also end the old session.
        if loses_access or data.get('password'):
            _end_session(user)

        return Response(UserSerializer(user).data)

    def delete(self, request, pk):
        """Delete a user (Admin only, except oneself)"""
        if request.user.pk == pk:
            return  Response({'detail': 'You cannot delete yourself'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            user = User.objects.get(pk=pk)
        except User.DoesNotExist:
            return Response({'detail': 'User does not exist'}, status=status.HTTP_404_NOT_FOUND)
        # WHEN/WHY: Movement.user used to be PROTECT, so this raised an
        # unhandled ProtectedError (HTTP 500) for any user with recorded
        # movements — account deletion never worked in practice. Movement.user
        # is now SET_NULL; the guard stays so any future protected reference
        # surfaces as a clean 400 instead of a 500.
        try:
            user.delete()
        except ProtectedError:
            return Response(
                {'detail': 'User still has protected history and cannot be deleted'},
                status=status.HTTP_400_BAD_REQUEST,
            )
        return Response(status=status.HTTP_204_NO_CONTENT)


class MeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        """Return the profil of the current user"""
        return Response(UserSerializer(request.user).data)

    # WHY: self-service profile edit. The admin-only UserDetailView.patch blocked
    # a Gestionnaire/Agent from changing their own name/email/avatar. This lets
    # any authenticated user edit ONLY their own safe fields (SelfUpdateSerializer
    # whitelists name/email/photo_url) — role/status/permissions are never
    # writable here. WHEN: added for CODE_REVIEW_PLAN #1.
    def patch(self, request):
        serializer = SelfUpdateSerializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(UserSerializer(request.user).data)


# WHY: a user must be able to change their OWN password from the profile screen.
# The only password-write path was admin-only (UserDetailView) and never checked
# the current password. WHEN: added during the PostgreSQL/Django wiring.
class ChangePasswordView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        current = request.data.get('current_password')
        new = request.data.get('new_password')
        if not current or not new:
            return Response({'detail': 'current_password and new_password required'},
                            status=status.HTTP_400_BAD_REQUEST)
        if len(new) < 8:
            return Response({'detail': 'Password too short'}, status=status.HTTP_400_BAD_REQUEST)
        if not request.user.check_password(current):
            return Response({'detail': 'Current password incorrect'}, status=status.HTTP_400_BAD_REQUEST)

        # WHEN/WHY: DRF serializers never run AUTH_PASSWORD_VALIDATORS on their
        # own; enforce the configured policy here (similarity to the user's own
        # attributes, common/numeric passwords, min length).
        try:
            validate_password_strength(new, user=request.user)
        except DjangoValidationError as exc:
            return Response({'detail': ' '.join(exc.messages)}, status=status.HTTP_400_BAD_REQUEST)

        request.user.set_password(new)
        request.user.save()

        # WHEN/WHY: rotate the session on password change so tokens minted for
        # the old password stop working (the old `sid` no longer matches). Fresh
        # tokens are returned so the caller's own session continues seamlessly.
        refresh = _issue_session_tokens(request.user)
        return Response({
            'detail': 'Password updated',
            'access': str(refresh.access_token),
            'refresh': str(refresh),
        })


# WHY: the accounts file (names, e-mails, roles, rights) is the most sensitive
# part of a backup. Re-entering the admin's password proves it is the admin at
# the keyboard, not someone using an unlocked session. The check is done HERE:
# a check done only in the app would protect nothing. Throttled ('export'
# scope) so this cannot be used to guess the password. WHEN: added with the
# split export (data / accounts). Passwords (even hashed) are never exported.
class AccountsExportView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'export'

    def post(self, request):
        password = request.data.get('password')
        if not password or not request.user.check_password(password):
            logger.warning('Accounts export refused for %s: wrong password', request.user.email)
            return Response({'detail': 'Incorrect password'}, status=status.HTTP_403_FORBIDDEN)

        users = User.objects.all().order_by('name')
        logger.info('Accounts exported by %s (%d accounts)', request.user.email, users.count())
        return Response({
            'format': 'economat-accounts',
            'version': 1,
            'exported_at': timezone.now().isoformat(),
            'exported_by': request.user.email,
            'accounts': UserSerializer(users, many=True).data,
        })


# WHY: clearing the active session frees the single-session lock immediately so
# the user can log in again (e.g. on another device). WHEN: added with the
# single-session feature.
class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        request.user.active_session_id = None
        request.user.session_started_at = None
        request.user.session_last_seen = None
        request.user.save(update_fields=['active_session_id', 'session_started_at', 'session_last_seen'])
        return Response({'detail': 'Logged out'})


# WHY: the frontend login screen has a "request an account" (Demande) flow that
# must work without authentication and create a PENDING account an admin later
# approves. The only create path was admin-only (UserListCreateView.post).
# WHEN: added during the PostgreSQL/Django wiring.
class RegisterView(APIView):
    permission_classes = [AllowAny]
    # WHEN/WHY: open registration with no throttle allowed unlimited pending-
    # account spam. Scoped rate lives in settings.
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'register'

    def post(self, request):
        data = {
            'name': request.data.get('name'),
            'email': request.data.get('email'),
            'password': request.data.get('password'),
            # Self-registration can never grant admin; default to econome unless
            # the request explicitly asks for cook.
            'role': UserRole.COOK if request.data.get('role') == UserRole.COOK else UserRole.ECONOME,
            'status': UserStatus.PENDING,
            'permissions': [],
        }
        serializer = CreateUserSerializer(data=data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(
            {'detail': 'Account requested', 'status': UserStatus.PENDING},
            status=status.HTTP_201_CREATED,
        )