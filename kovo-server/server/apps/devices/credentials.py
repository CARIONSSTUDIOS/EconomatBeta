"""The device credential: `X-Kovo-Device: <device id>.<secret>`.

The app sends it at sign-in. Its session is then tied to the device, so
revoking the device ends that session at once. Without the header, signing
in still works (devices are recorded and revocable for now; requiring them
comes later, once every tablet is enrolled: plan §11, question 1).
"""
import hashlib
import hmac
import secrets

from django.utils import timezone

from apps.accounts.models import User
from apps.accounts.sessions import end_session
from apps.common.errors import KovoError
from .models import Device

HEADER = 'X-Kovo-Device'
_ID_ALPHABET = '23456789abcdefghjkmnpqrstuvwxyz'


def new_device_id():
    return 'dv_' + ''.join(secrets.choice(_ID_ALPHABET) for _ in range(16))


def hash_secret(secret):
    return hashlib.sha256(secret.encode()).hexdigest()


def device_from_request(request):
    """The enrolled device that sent the request, None without the header.
    A credential that's unknown or revoked is refused: the app then asks
    for a new activation."""
    raw = request.headers.get(HEADER)
    if not raw:
        return None
    device_id, _, secret = raw.partition('.')
    device = Device.objects.filter(pk=device_id[:24]).first() if device_id else None
    digest = hash_secret(secret)
    if device is None or not hmac.compare_digest(digest, device.secret_hash):
        raise KovoError('device_unknown', 'This device is not enrolled here: activate it again', status=401)
    if device.revoked_at is not None:
        raise KovoError('device_revoked', 'This device was removed by an admin: activate it again', status=401)
    return device


def seen(device_id):
    if device_id:
        Device.objects.filter(pk=device_id, revoked_at=None).update(last_seen_at=timezone.now())


def sign_out(device):
    """Ends every session opened on this device."""
    for user in User.objects.filter(session_device_id=device.pk):
        end_session(user)
