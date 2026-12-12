import time
from urllib.parse import quote

from django.conf import settings
from django.contrib.auth import logout
from django.shortcuts import redirect

OPEN_PATHS = {'/login/', '/login/code/', '/health/live', '/health/ready'}
# The pages run no script and load nothing from elsewhere.
POLICY = ("default-src 'none'; style-src 'unsafe-inline'; img-src 'self' data:; form-action 'self'; "
          "frame-ancestors 'none'; base-uri 'none'")
# Writing the session on every click would cost one write per page.
_LAST_SEEN_WRITE_SECONDS = 30


class OperatorRequiredMiddleware:
    """Every page but sign-in needs a signed-in operator. A session nobody
    used for SESSION_IDLE_SECONDS ends. No page may be cached or framed."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        if request.path not in OPEN_PATHS:
            if not request.user.is_authenticated:
                return redirect('/login/?next=' + quote(request.get_full_path()))
            now = time.time()
            last_seen = request.session.get('last_seen', 0)
            if now - last_seen > settings.SESSION_IDLE_SECONDS:
                logout(request)
                return redirect('/login/?idle=1')
            if now - last_seen > _LAST_SEEN_WRITE_SECONDS:
                request.session['last_seen'] = now
        response = self.get_response(request)
        response.setdefault('Content-Security-Policy', POLICY)
        response.setdefault('Cache-Control', 'no-store')
        return response
