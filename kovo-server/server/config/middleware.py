import logging
import re
import time
import uuid

from django.conf import settings
from django.http import JsonResponse

from apps.common.net import client_ip
from .logging import request_id_var

access_log = logging.getLogger('kovo.access')

_REQUEST_ID = re.compile(r'^[A-Za-z0-9._-]{8,64}$')


class RequestIdMiddleware:
    """Gives each request an id, logs it once, and returns it in X-Request-ID.

    The access log keeps the address and the path, never what was sent (no
    body, no query string: a search can contain a name).
    """

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        incoming = request.headers.get('X-Request-ID', '')
        request_id = incoming if _REQUEST_ID.match(incoming) else uuid.uuid4().hex
        token = request_id_var.set(request_id)
        started = time.monotonic()
        try:
            response = self.get_response(request)
            response['X-Request-ID'] = request_id
            if not request.path.startswith('/api/health/'):
                user = getattr(request, 'user', None)
                access_log.info(
                    '%s %s %s', request.method, request.path, response.status_code,
                    extra={
                        'method': request.method,
                        'path': request.path,
                        'status': response.status_code,
                        'duration_ms': round((time.monotonic() - started) * 1000),
                        'user_id': user.pk if getattr(user, 'is_authenticated', False) else None,
                        'ip': client_ip(request),
                    },
                )
            return response
        finally:
            request_id_var.reset(token)


def version_tuple(value):
    """'2.10.1' -> (2, 10, 1). Anything unreadable counts as the oldest version."""
    parts = []
    for part in str(value).split('.')[:3]:
        digits = re.match(r'\d+', part)
        if digits is None:
            return (0,)
        parts.append(int(digits.group()))
    return tuple(parts) or (0,)


class AppVersionMiddleware:
    """The app sends X-App-Version with each request. One older than
    KOVO_MIN_APP_VERSION gets "Update the app" instead of failing in odd ways."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        minimum = settings.KOVO_MIN_APP_VERSION
        sent = request.headers.get('X-App-Version')
        if (minimum and sent is not None and not request.path.startswith('/api/health/')
                and version_tuple(sent) < version_tuple(minimum)):
            return JsonResponse(
                {'detail': 'Update the app', 'code': 'app_update_required', 'min_version': minimum},
                status=426,
            )
        return self.get_response(request)
