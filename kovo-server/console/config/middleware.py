import logging
import re
import time
import uuid

from apps.common.net import client_ip
from .logging import request_id_var

access_log = logging.getLogger('kovo.access')

_REQUEST_ID = re.compile(r'^[A-Za-z0-9._-]{8,64}$')


class RequestIdMiddleware:
    """Gives each request an id, logs it once, and returns it in X-Request-ID.

    The access log keeps the address and the path, never what was sent: no
    body, no query string (an activation key must never land in a log).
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
            if not request.path.startswith('/health/'):
                user = getattr(request, 'user', None)
                access_log.info(
                    '%s %s %s', request.method, request.path, response.status_code,
                    extra={
                        'method': request.method,
                        'path': request.path,
                        'status': response.status_code,
                        'duration_ms': round((time.monotonic() - started) * 1000),
                        'operator_id': user.pk if getattr(user, 'is_authenticated', False) else None,
                        'ip': client_ip(request),
                    },
                )
            return response
        finally:
            request_id_var.reset(token)
