import logging

from django.core.cache import cache
from rest_framework.exceptions import Throttled

from apps.common.errors import KovoError

logger = logging.getLogger(__name__)

# Wrong passwords allowed per minute on the routes that ask for it again
# (and on the password change). Only failures count, so an admin doing a
# restore (export, reset, previews, restores: several calls in a row) is never
# blocked.
MAX_FAILURES = 5
WINDOW_SECONDS = 60


def _take_try(user):
    """Takes one of this minute's tries before the password is looked at, or
    raises Throttled when none is left. Each try is its own cache key, created
    with add(): atomic even on the database cache, whose incr() isn't, so
    parallel requests get no extra tries."""
    for slot in range(MAX_FAILURES):
        key = f'kovo:password-failures:{user.pk}:{slot}'
        if cache.add(key, 1, WINDOW_SECONDS):
            return key
    raise Throttled(wait=WINDOW_SECONDS)


def check_password_limited(user, password):
    """user.check_password(), with at most MAX_FAILURES wrong ones a minute.
    A right password gives its try back, so only failures count."""
    key = _take_try(user)
    if password and user.check_password(password):
        cache.delete(key)
        return True
    return False


def confirm_password(request, action):
    """Exports, restores and the reset ask for the admin's password again: an
    unlocked session isn't enough. The check is on the server: one in the
    app alone would protect nothing."""
    password = request.data.get('password')
    if check_password_limited(request.user, str(password) if password else ''):
        return
    logger.warning('%s refused for user %s: wrong password', action, request.user.pk)
    raise KovoError('password_incorrect', 'Incorrect password', status=403)