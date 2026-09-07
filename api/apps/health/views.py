from django.http import JsonResponse
from django.db import connections
from django.db.utils import OperationalError

def health_check(request):
    db_status = "ok"
    http_status = 200

    try:
        conn = connections["default"]
        conn.ensure_connection()    # Force the function if it doesn't exists yet
        with conn.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
    except OperationalError as e:
        db_status = f"error: {e}"
        http_status = 503
    except Exception as e:
        db_status = f"unexpected error: {e}"
        http_status = 503

    return JsonResponse(
        {
            "status": "ok" if http_status == 200 else "unhealthy",
            "database": db_status,
        },
        status=http_status,
    )