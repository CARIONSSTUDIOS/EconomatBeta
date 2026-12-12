"""Secrets made from the console's two master secrets, never stored.

Each restaurant server gets its own keys, one per purpose, worked out from a
master secret and the restaurant's id. The console can always work them out
again, so its database holds no secret at all. Raising a restaurant's
generation number replaces that key (rotation).

- enrol key     (KOVO_ACTIVATION_SECRET): the activation service signs
                enrolment tokens with it; the restaurant checks them.
- platform key  (KOVO_CONSOLE_SECRET): the console signs its requests to
                the restaurant's /api/platform/ routes with it. The public
                activation service never has this master secret.
- key pepper    (KOVO_ACTIVATION_SECRET): hashes the activation keys.
"""
import base64
import hashlib
import hmac

from django.conf import settings
from django.core.exceptions import ImproperlyConfigured

ENROL_SALT = 'kovo.enrol'
ENROL_MAX_AGE = 600


def derive(master, purpose, *parts):
    if not master:
        raise ImproperlyConfigured(f'No master secret for "{purpose}" in this part of the console')
    message = '\x1f'.join(['kovo', purpose, *[str(p) for p in parts]]).encode()
    raw = hmac.new(master.encode(), message, hashlib.sha256).digest()
    return base64.urlsafe_b64encode(raw).rstrip(b'=').decode()


def enrol_key(restaurant):
    return derive(settings.KOVO_ACTIVATION_SECRET, 'enrol', restaurant.id, restaurant.enrol_key_generation)


def platform_key(restaurant):
    return derive(settings.KOVO_CONSOLE_SECRET, 'platform', restaurant.id, restaurant.platform_key_generation)


def key_pepper():
    return derive(settings.KOVO_ACTIVATION_SECRET, 'activation-keys')
