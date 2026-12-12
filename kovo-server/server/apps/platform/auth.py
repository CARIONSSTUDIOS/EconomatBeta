"""Checks that a /api/platform/ request comes from the console.

    Authorization: KovoPlatform t=<unix time>,n=<random>,s=<signature>
    signature = HMAC-SHA256(KOVO_PLATFORM_KEY,
                            t \\n n \\n METHOD \\n path \\n SHA-256 hex of the body)

Refused: no key on this server (the routes then don't exist), a time more
than 5 minutes off, a nonce already seen, or a wrong signature. Caddy also
answers 404 for /api/platform/ from the internet: only the console, on the
same machine, ever reaches these routes.
"""
import hashlib
import hmac
import re
import time

from django.conf import settings
from django.core.cache import cache

from apps.common.errors import KovoError

MAX_SKEW_SECONDS = 300
_HEADER = re.compile(r'^KovoPlatform t=(\d{1,12}),n=([0-9a-f]{16,64}),s=([0-9a-f]{64})$')


def signature(key, timestamp, nonce, method, path, body):
    message = '\n'.join([timestamp, nonce, method.upper(), path, hashlib.sha256(body).hexdigest()])
    return hmac.new(key.encode(), message.encode(), hashlib.sha256).hexdigest()


def check_request(request):
    if not settings.KOVO_PLATFORM_KEY:
        raise KovoError('not_found', 'Not found', status=404)
    match = _HEADER.match(request.headers.get('Authorization', ''))
    refused = KovoError('platform_auth_failed', 'Not signed by the console', status=401)
    if match is None:
        raise refused
    timestamp, nonce, sent = match.groups()
    if abs(time.time() - int(timestamp)) > MAX_SKEW_SECONDS:
        raise refused
    expected = signature(settings.KOVO_PLATFORM_KEY, timestamp, nonce, request.method, request.path,
                         request.body)
    if not hmac.compare_digest(expected, sent):
        raise refused
    # Last: only a correctly signed request uses up its nonce.
    if not cache.add(f'kovo:platform-nonce:{nonce}', 1, 2 * MAX_SKEW_SECONDS):
        raise refused
