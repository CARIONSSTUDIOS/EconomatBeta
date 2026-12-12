"""The restaurant's "today".

The server runs in UTC; a tablet's own clock can be wrong. Every stock rule
(expired, expires soon, FEFO) uses the date in the restaurant's time zone, as
given here, and the clients get it from the server (review R3).
"""
import zoneinfo
from datetime import datetime
from functools import lru_cache

from django.utils import timezone


@lru_cache(maxsize=1)
def available_time_zones():
    return frozenset(zoneinfo.available_timezones())


def restaurant_zone():
    from .models import RestaurantSettings
    try:
        return zoneinfo.ZoneInfo(RestaurantSettings.load().time_zone)
    except (zoneinfo.ZoneInfoNotFoundError, ValueError):
        return zoneinfo.ZoneInfo('UTC')


def local_now():
    return timezone.now().astimezone(restaurant_zone())


def local_today():
    return local_now().date()


def start_of_local_day(day):
    """The UTC moment a local calendar day begins (for created_at filters)."""
    return datetime(day.year, day.month, day.day, tzinfo=restaurant_zone())
