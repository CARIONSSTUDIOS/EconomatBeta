"""The console's calls to a restaurant server's /api/platform/ routes.

They go straight to the server on this machine (127.0.0.1:<port>), never
through Caddy, which refuses /api/platform/ from the internet. Each request
is signed with that restaurant's platform key:

    Authorization: KovoPlatform t=<unix time>,n=<random>,s=<signature>
    signature = HMAC-SHA256(platform key,
                            t \\n n \\n METHOD \\n path \\n SHA-256 hex of the body)

The server refuses a time more than 5 minutes off, and a nonce seen before.
"""
import hashlib
import hmac
import json
import secrets
import time
import urllib.error
import urllib.request

from django.conf import settings

from . import derived

TIMEOUT_SECONDS = 5


class PlatformError(Exception):
    def __init__(self, code, detail, status=None):
        super().__init__(detail)
        self.code = code
        self.detail = detail
        self.status = status


def signature(key, timestamp, nonce, method, path, body):
    message = '\n'.join([timestamp, nonce, method.upper(), path, hashlib.sha256(body).hexdigest()])
    return hmac.new(key.encode(), message.encode(), hashlib.sha256).hexdigest()


def _send(url, method, body, headers):
    """One HTTP request: (status, parsed JSON). Replaced in tests."""
    request = urllib.request.Request(url, data=body if method != 'GET' else None, method=method, headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
            return response.status, json.loads(response.read() or b'{}')
    except urllib.error.HTTPError as exc:
        try:
            return exc.code, json.loads(exc.read() or b'{}')
        except ValueError:
            return exc.code, {}


transport = _send


def call(restaurant, method, route, payload=None):
    if not restaurant.port:
        raise PlatformError('not_provisioned', 'This restaurant has no server yet')
    path = f'/api/platform/{route}'
    body = json.dumps(payload or {}).encode() if method != 'GET' else b''
    timestamp, nonce = str(int(time.time())), secrets.token_hex(12)
    sign = signature(derived.platform_key(restaurant), timestamp, nonce, method, path, body)
    headers = {
        'Host': restaurant.host,
        'Authorization': f'KovoPlatform t={timestamp},n={nonce},s={sign}',
        'Content-Type': 'application/json',
        'User-Agent': f'kovo-console/{settings.KOVO_VERSION}',
    }
    url = f'http://{settings.KOVO_PLATFORM_HOST}:{restaurant.port}{path}'
    try:
        status, data = transport(url, method, body, headers)
    except (OSError, ValueError) as exc:
        raise PlatformError('unreachable', f'The restaurant server does not answer ({exc.__class__.__name__})')
    if status >= 400:
        raise PlatformError(str(data.get('code') or 'error'), str(data.get('detail') or f'HTTP {status}'), status)
    return data


def status(restaurant):
    return call(restaurant, 'GET', 'status/')


def owner_state(restaurant):
    return call(restaurant, 'POST', 'owner/state/', {'email': restaurant.owner_email})


def create_owner(restaurant, operator):
    return call(restaurant, 'POST', 'owner/', {'email': restaurant.owner_email, 'name': restaurant.owner_name,
                                               'operator': operator})


def confirm_owner(restaurant, operator):
    return call(restaurant, 'POST', 'owner/confirm/', {'email': restaurant.owner_email, 'operator': operator})


def refuse_owner(restaurant, operator):
    return call(restaurant, 'POST', 'owner/refuse/', {'email': restaurant.owner_email, 'operator': operator})


def devices(restaurant):
    return call(restaurant, 'GET', 'devices/')


def revoke_device(restaurant, activation_id, operator):
    return call(restaurant, 'POST', 'devices/revoke/', {'activation_id': activation_id, 'operator': operator})
