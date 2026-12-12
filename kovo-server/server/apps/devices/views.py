import secrets

from django.conf import settings
from django.core import signing
from django.db import IntegrityError, transaction
from django.utils import timezone
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle

from apps.accounts.models import User
from apps.accounts.permissions import IsAdmin
from apps.common.errors import KovoError
from apps.common.parsing import to_text
from apps.common.views import KovoView
from apps.system.audit import audit
from . import credentials
from .models import Device

# Shared with the console (console/apps/registry/derived.py).
ENROL_SALT = 'kovo.enrol'
ENROL_MAX_AGE = 600


def device_row(device, signed_in=None):
    return {
        'id': device.id,
        'name': device.name,
        'platform': device.platform,
        'app_version': device.app_version,
        'enrolled_at': device.enrolled_at.isoformat(),
        'last_seen_at': device.last_seen_at.isoformat() if device.last_seen_at else None,
        'revoked_at': device.revoked_at.isoformat() if device.revoked_at else None,
        'revoked_by': device.revoked_by_name,
        'signed_in': (signed_in or {}).get(device.id, []),
    }


def signed_in_by_device():
    rows = User.objects.exclude(session_device_id='').exclude(active_session_id=None)
    found = {}
    for user in rows.only('id', 'name', 'session_device_id'):
        found.setdefault(user.session_device_id, []).append({'id': user.id, 'name': user.name})
    return found


def revoke(device, by_name):
    """Revokes the device and signs out whoever is signed in on it."""
    with transaction.atomic():
        if device.revoked_at is None:
            device.revoked_at = timezone.now()
            device.revoked_by_name = by_name[:100]
            device.save(update_fields=['revoked_at', 'revoked_by_name'])
        credentials.sign_out(device)


class EnrolView(KovoView):
    """A device activated by the console gets its own credential here.

    It sends the enrolment token the activation service gave it, signed with
    this restaurant's enrolment key, within 10 minutes. The credential comes
    back once; the device keeps it in its Keychain or Keystore.
    """

    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'login'
    terms_exempt = True

    def post(self, request):
        if not settings.KOVO_ENROL_KEY:
            raise KovoError('enrolment_closed', 'This server does not take enrolments', status=403)
        token = str(request.data.get('token') or '')
        try:
            claims = signing.loads(token, key=settings.KOVO_ENROL_KEY, salt=ENROL_SALT, max_age=ENROL_MAX_AGE)
        except signing.SignatureExpired:
            raise KovoError('enrolment_expired', 'This enrolment is too old: activate the device again')
        except signing.BadSignature:
            raise KovoError('enrolment_invalid', 'This enrolment token is not valid here')
        if not isinstance(claims, dict) or claims.get('r') != settings.KOVO_RESTAURANT_ID or not claims.get('a'):
            raise KovoError('enrolment_invalid', 'This enrolment token is not valid here')

        secret = secrets.token_urlsafe(32)
        try:
            with transaction.atomic():
                device = Device.objects.create(
                    id=credentials.new_device_id(), activation_id=str(claims['a'])[:24],
                    name=str(claims.get('n') or 'Device')[:60], platform=str(claims.get('p') or '')[:20],
                    app_version=str(claims.get('v') or '')[:20], secret_hash=credentials.hash_secret(secret),
                )
                audit('Activation', 'device.enrolled', device, platform=device.platform)
        except IntegrityError:
            raise KovoError('enrolment_used', 'This enrolment was already used: activate the device again',
                            status=409)
        return Response({'device': device_row(device), 'credential': f'{device.id}.{secret}'}, status=201)


class DeviceListView(KovoView):
    """The enrolled devices, with who is signed in on each. Admins only."""

    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        signed_in = signed_in_by_device()
        devices = Device.objects.all()
        if request.query_params.get('include_revoked') != '1':
            devices = devices.filter(revoked_at=None)
        return Response([device_row(d, signed_in) for d in devices])


def _get_device(pk):
    device = Device.objects.filter(pk=pk).first()
    if device is None:
        raise KovoError('not_found', 'Device does not exist', status=404)
    return device


class DeviceDetailView(KovoView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def patch(self, request, pk):
        device = _get_device(pk)
        name = to_text(request.data.get('name'), 'name', 60)
        if name != device.name:
            with transaction.atomic():
                old = device.name
                device.name = name
                device.save(update_fields=['name'])
                audit(request.user, 'device.renamed', device, from_name=old)
        return Response(device_row(device, signed_in_by_device()))


class DeviceRevokeView(KovoView):
    """A lost or replaced tablet: revoked in one tap, signed out at once."""

    permission_classes = [IsAuthenticated, IsAdmin]

    def post(self, request, pk):
        device = _get_device(pk)
        was_active = device.revoked_at is None
        with transaction.atomic():
            revoke(device, request.user.name)
            if was_active:
                audit(request.user, 'device.revoked', device)
        return Response(device_row(device, signed_in_by_device()))
