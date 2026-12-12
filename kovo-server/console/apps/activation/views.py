"""The public activation service, at https://activate.kovo-app.net (plan §2).

    POST /api/activate/  an activation key -> the restaurant's address, and for
                         a device, an enrolment token for its restaurant server
    POST /api/locate/    an activated device asks "where is my restaurant now?"
    GET  /               the web activation page: type the key, land on the
                         restaurant's own address (the bookmark)

No cookie, no session, no tracker. Every refused key gets the same answer,
whatever the reason (unknown, revoked, expired, used up, restaurant not
active), and each address only gets a few tries. Typing mistakes are told
apart: the check character is public, so that reveals nothing.
"""
import hashlib
import hmac
import json
import secrets

from django.core import signing
from django.db import transaction
from django.http import JsonResponse
from django.shortcuts import render
from django.utils import timezone
from django.views.decorators.http import require_POST, require_safe

from apps.common import ratelimit
from apps.common.net import client_ip
from apps.registry import keys
from apps.registry.derived import ENROL_MAX_AGE, ENROL_SALT, enrol_key, key_pepper
from apps.registry.events import record
from apps.registry.models import Activation, ActivationKey, Status

ACTIVATE_LIMITS = [(10, 60), (50, 86400)]
LOCATE_LIMITS = [(30, 60)]
PLATFORMS = ('ios', 'ipados', 'android', 'macos', 'windows', 'linux')
MAX_BODY_BYTES = 4096

PAGE_POLICY = ("default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; connect-src 'self'; "
               "form-action 'self'; frame-ancestors 'none'; base-uri 'none'")


def _error(code, detail, status, **extra):
    return JsonResponse({'detail': detail, 'code': code, **extra}, status=status)


def _throttled(limits):
    return _error('throttled', 'Too many attempts. Try again later.', 429, retry_after=ratelimit.retry_after(limits))


def _body(request):
    if len(request.body) > MAX_BODY_BYTES:
        raise ValueError('too large')
    data = json.loads(request.body or b'{}')
    if not isinstance(data, dict):
        raise ValueError('not an object')
    return data


def _secret_hash(secret):
    return hashlib.sha256(secret.encode()).hexdigest()


def _public(restaurant):
    return {'id': restaurant.id, 'slug': restaurant.slug, 'name': restaurant.name, 'url': restaurant.url}


def _device_fields(raw):
    if not isinstance(raw, dict):
        return None, _error('invalid', 'device is required', 400, field='device')
    name = str(raw.get('name') or '').strip()
    platform = str(raw.get('platform') or '').strip().lower()
    app_version = str(raw.get('app_version') or '').strip()
    if not 1 <= len(name) <= 60:
        return None, _error('invalid', 'device.name: 1 to 60 characters', 400, field='device.name')
    if platform not in PLATFORMS:
        return None, _error('invalid', 'device.platform: ' + ', '.join(PLATFORMS), 400, field='device.platform')
    if len(app_version) > 20:
        return None, _error('invalid', 'device.app_version: at most 20 characters', 400, field='device.app_version')
    return {'name': name, 'platform': platform, 'app_version': app_version}, None


@require_POST
def activate(request):
    if not ratelimit.hit('activate', client_ip(request), ACTIVATE_LIMITS):
        return _throttled(ACTIVATE_LIMITS)
    try:
        data = _body(request)
    except ValueError:
        return _error('invalid', 'Send a JSON object', 400)
    chars, problem = keys.normalize(data.get('key'))
    if problem:
        return _error('key_typo', 'Check the key: it was mistyped', 400, problem=problem)
    kind = data.get('kind', 'device')
    if kind not in ('device', 'web'):
        return _error('invalid', 'kind: device or web', 400, field='kind')
    device = None
    if kind == 'device':
        device, error = _device_fields(data.get('device'))
        if error:
            return error

    now = timezone.now()
    with transaction.atomic():
        stored = (ActivationKey.objects.select_for_update(of=('self',)).select_related('restaurant')
                  .filter(key_hash=keys.digest(chars, key_pepper())).first())
        if stored is None or not stored.usable(now) or stored.restaurant.status != Status.ACTIVE:
            return _error('invalid_key', 'This key is not valid', 400)
        restaurant = stored.restaurant
        # A browser only needs the address: it holds no device credential.
        if kind == 'web':
            return JsonResponse({'restaurant': _public(restaurant)})
        locate_secret = secrets.token_urlsafe(32)
        activation = Activation.objects.create(
            restaurant=restaurant, key=stored, device_name=device['name'], platform=device['platform'],
            app_version=device['app_version'], locate_secret_hash=_secret_hash(locate_secret),
        )
        stored.uses += 1
        stored.last_used_at = now
        stored.save(update_fields=['uses', 'last_used_at'])
        record('activation service', 'activation.created', restaurant, activation=activation.id,
               device=device['name'], platform=device['platform'], key=stored.hint)

    # The device sends this to its restaurant server within 10 minutes, which
    # then issues the device's own credential (POST /api/devices/enrol/).
    token = signing.dumps(
        {'r': restaurant.id, 'a': activation.id, 'n': device['name'], 'p': device['platform'],
         'v': device['app_version']},
        key=enrol_key(restaurant), salt=ENROL_SALT,
    )
    return JsonResponse({
        'restaurant': _public(restaurant),
        'activation': {'id': activation.id, 'locate_secret': locate_secret},
        'enrolment': {'token': token, 'expires_in': ENROL_MAX_AGE},
    }, status=201)


@require_POST
def locate(request):
    """For a device whose stored address stops answering. Daily work never
    comes here: only this question, now and then."""
    if not ratelimit.hit('locate', client_ip(request), LOCATE_LIMITS):
        return _throttled(LOCATE_LIMITS)
    try:
        data = _body(request)
    except ValueError:
        return _error('invalid', 'Send a JSON object', 400)
    activation_id = str(data.get('activation_id') or '')[:24]
    digest = _secret_hash(str(data.get('locate_secret') or ''))
    activation = (Activation.objects.select_related('restaurant').filter(pk=activation_id).first()
                  if activation_id else None)
    if (activation is None or activation.revoked_at is not None
            or not hmac.compare_digest(digest, activation.locate_secret_hash)):
        return _error('invalid_activation', 'This device is not activated', 401)
    Activation.objects.filter(pk=activation.pk).update(last_located_at=timezone.now())
    restaurant = activation.restaurant
    serving = restaurant.status in (Status.ACTIVE, Status.SUSPENDED)
    return JsonResponse({'restaurant': {
        **_public(restaurant),
        'url': restaurant.url if serving else None,
        'status': restaurant.status if serving else 'closed',
    }})


@require_safe
def page(request):
    response = render(request, 'activation/page.html')
    response['Content-Security-Policy'] = PAGE_POLICY
    response['Cache-Control'] = 'public, max-age=300'
    return response


@require_safe
def script(request):
    response = render(request, 'activation/activate.js', content_type='text/javascript; charset=utf-8')
    response['Cache-Control'] = 'public, max-age=3600'
    return response


def not_found(request, exception=None):
    return JsonResponse({'detail': 'Not found', 'code': 'not_found'}, status=404)


def server_error(request):
    return JsonResponse({'detail': 'Server error', 'code': 'server_error'}, status=500)
