import logging

from django.http import JsonResponse
from django.db import connections
from django.db.utils import OperationalError

logger = logging.getLogger(__name__)

def health_check(request):
    db_status = "ok"
    http_status = 200

    try:
        conn = connections["default"]
        conn.ensure_connection()    # Force the function if it doesn't exists yet
        with conn.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
    # WHEN/WHY: this endpoint is public; the raw exception text (host, port,
    # database name, driver messages) is now only written to the server log.
    except OperationalError:
        logger.exception('Health check: database unavailable')
        db_status = "error"
        http_status = 503
    except Exception:
        logger.exception('Health check: unexpected error')
        db_status = "error"
        http_status = 503

    return JsonResponse(
        {
            "status": "ok" if http_status == 200 else "unhealthy",
            "database": db_status,
        },
        status=http_status,
    )