"""The single session per person, and how its tokens reach the client.

The app keeps the tokens itself (Authorization: Bearer). The web asks for
them as cookies instead (`"cookie": true` at sign-in): HttpOnly, so no script
can read them, and SameSite=Strict, so no other site can use them.
"""
import uuid
from datetime import timedelta

from django.conf import settings
from django.utils import timezone
from rest_framework.response import Response
from rest_framework_simplejwt.settings import api_settings as jwt_settings
from rest_framework_simplejwt.tokens import RefreshToken

ACCESS_COOKIE = 'kovo_access'
REFRESH_COOKIE = 'kovo_refresh'
REFRESH_PATH = '/api/accounts/token/refresh/'
# Writing "last seen" on every request would cost one write per call.
_LAST_SEEN_WRITE_INTERVAL = timedelta(seconds=60)


def issue_session(user, device_id=''):
    """A new session replaces any other: the newest sign-in always wins, so a
    closed browser can never lock the account. `device_id`: the enrolled
    device it's opened on, if any."""
    now = timezone.now()
    user.active_session_id = uuid.uuid4()
    user.session_started_at = now
    user.session_last_seen = now
    user.session_device_id = device_id or ''
    user.last_login = now
    user.save(update_fields=['active_session_id', 'session_started_at', 'session_last_seen', 'session_device_id',
                             'last_login'])
    refresh = RefreshToken.for_user(user)
    refresh['sid'] = str(user.active_session_id)
    refresh['role'] = user.role
    if device_id:
        refresh['dev'] = device_id
    return refresh


def end_session(user):
    user.active_session_id = None
    user.session_started_at = None
    user.session_last_seen = None
    user.session_device_id = ''
    user.save(update_fields=['active_session_id', 'session_started_at', 'session_last_seen', 'session_device_id'])


def session_matches(user, token):
    return user.active_session_id is not None and str(user.active_session_id) == str(token.get('sid') or '')


def session_is_idle(user, now):
    last_seen = user.session_last_seen or user.session_started_at
    return last_seen is not None and now - last_seen > settings.SESSION_IDLE_TIMEOUT


def touch_session(user, now):
    last_seen = user.session_last_seen or user.session_started_at
    if last_seen is None or now - last_seen > _LAST_SEEN_WRITE_INTERVAL:
        user.session_last_seen = now
        user.save(update_fields=['session_last_seen'])


def wants_cookies(request):
    return request.data.get('cookie') is True


def session_response(request, refresh, body, status=200):
    """Tokens in the body for the app, or as cookies for the web."""
    if wants_cookies(request):
        response = Response(body, status=status)
        set_auth_cookies(response, refresh)
        return response
    return Response({**body, 'access': str(refresh.access_token), 'refresh': str(refresh)}, status=status)


def set_access_cookie(response, access):
    response.set_cookie(
        ACCESS_COOKIE, str(access), max_age=int(jwt_settings.ACCESS_TOKEN_LIFETIME.total_seconds()),
        httponly=True, secure=settings.KOVO_COOKIE_SECURE, samesite='Strict', path='/api/',
    )


def set_auth_cookies(response, refresh):
    set_access_cookie(response, refresh.access_token)
    response.set_cookie(
        REFRESH_COOKIE, str(refresh), max_age=int(jwt_settings.REFRESH_TOKEN_LIFETIME.total_seconds()),
        httponly=True, secure=settings.KOVO_COOKIE_SECURE, samesite='Strict', path=REFRESH_PATH,
    )


def clear_auth_cookies(response):
    response.delete_cookie(ACCESS_COOKIE, path='/api/', samesite='Strict')
    response.delete_cookie(REFRESH_COOKIE, path=REFRESH_PATH, samesite='Strict')
