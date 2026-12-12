from django.utils import timezone
from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import SAFE_METHODS
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import InvalidToken

from .sessions import ACCESS_COOKIE, end_session, session_is_idle, session_matches, touch_session

# Header the web must add to every write made with its cookie. Another site
# can't add custom headers to a request it forges, so with SameSite=Strict
# this closes cross-site request forgery for older browsers too.
CSRF_HEADER = 'X-Kovo-Request'


class SessionJWTAuthentication(JWTAuthentication):
    """A token (header or cookie) is only good for the person's live session.

    Rejected when: the session was replaced by a newer sign-in, ended by
    logout, a password change or an admin, or left idle longer than
    SESSION_IDLE_TIMEOUT; or the account is no longer active.
    """

    def authenticate(self, request):
        if self.get_header(request) is not None:
            return super().authenticate(request)
        raw_token = request.COOKIES.get(ACCESS_COOKIE)
        if not raw_token:
            return None
        validated_token = self.get_validated_token(raw_token.encode())
        user = self.get_user(validated_token)
        if request.method not in SAFE_METHODS and request.headers.get(CSRF_HEADER) != '1':
            raise PermissionDenied(detail=f'{CSRF_HEADER} header missing', code='csrf_header_missing')
        return user, validated_token

    def get_user(self, validated_token):
        user = super().get_user(validated_token)
        if not session_matches(user, validated_token):
            raise InvalidToken('Session is no longer active')
        now = timezone.now()
        if session_is_idle(user, now):
            end_session(user)
            raise InvalidToken('Session expired through inactivity')
        touch_session(user, now)
        return user
