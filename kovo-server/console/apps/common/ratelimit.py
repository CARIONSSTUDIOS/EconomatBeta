"""Counting attempts per address or per account, in the shared cache.

Each limit is (how many, per how many seconds). The counter of a window is
one cache entry: in production the database cache, shared by every worker.
"""
import time

from django.core.cache import cache


def _bucket(scope, ident, window):
    return f'kovo:rl:{scope}:{ident}:{window}:{int(time.time() // window)}'


def count(scope, ident, window):
    return cache.get(_bucket(scope, ident, window), 0)


def hit(scope, ident, limits):
    """Counts one attempt. False once any limit is passed."""
    allowed = True
    for limit, window in limits:
        key = _bucket(scope, ident, window)
        if cache.add(key, 1, window + 5):
            current = 1
        else:
            try:
                current = cache.incr(key)
            except ValueError:  # expired between add() and incr()
                cache.set(key, 1, window + 5)
                current = 1
        if current > limit:
            allowed = False
    return allowed


def blocked(scope, ident, limits):
    """True while any limit is already reached (without counting)."""
    return any(count(scope, ident, window) >= limit for limit, window in limits)


def retry_after(limits):
    """Seconds until the longest window that could be blocking starts over."""
    now = time.time()
    return max(int(window - now % window) + 1 for _, window in limits)
