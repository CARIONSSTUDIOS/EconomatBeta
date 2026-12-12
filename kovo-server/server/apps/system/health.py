import logging

from django.db import connection
from django.http import JsonResponse
from django.views.decorators.http import require_safe

logger = logging.getLogger(__name__)


@require_safe
def live(request):
    """The process answers. Says nothing about the database."""
    return JsonResponse({'status': 'ok'})


@require_safe
def ready(request):
    """Can serve requests: the database answers. Public, so the reason for a
    failure goes to the server log only."""
    try:
        connection.ensure_connection()
        with connection.cursor() as cursor:
            cursor.execute('SELECT 1')
            cursor.fetchone()
    except Exception:
        logger.exception('Readiness check: database unavailable')
        return JsonResponse({'status': 'unavailable'}, status=503)
    return JsonResponse({'status': 'ok'})
