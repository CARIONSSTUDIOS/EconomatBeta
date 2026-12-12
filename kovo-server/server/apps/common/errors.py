"""Every error answer has the same shape: {"detail": ..., "code": ...}.

`code` is stable and is what the app and the web translate. `detail` is plain
English for logs and developers. Some answers carry extra fields (the lot that
must go first, the current terms version...).
"""
from django.http import JsonResponse
from rest_framework import status as http
from rest_framework.exceptions import APIException, ValidationError
from rest_framework.views import exception_handler as drf_exception_handler


class KovoError(APIException):
    """A refusal the client can act on. Raising it inside a transaction rolls
    back every write made so far, so a refused request never half-applies."""

    status_code = http.HTTP_400_BAD_REQUEST

    def __init__(self, code, detail, status=None, **extra):
        super().__init__(detail=detail, code=code)
        self.kovo_code = code
        self.extra = extra
        if status is not None:
            self.status_code = status


def exception_handler(exc, context):
    response = drf_exception_handler(exc, context)
    if response is None:
        return None
    if isinstance(exc, KovoError):
        response.data = {'detail': str(exc.detail), 'code': exc.kovo_code, **exc.extra}
    elif isinstance(exc, ValidationError):
        response.data = {'detail': 'Invalid input', 'code': 'invalid', 'fields': exc.get_full_details()}
    else:
        detail = response.data.get('detail') if isinstance(response.data, dict) else None
        code = getattr(detail, 'code', None) or getattr(exc, 'default_code', 'error')
        response.data = {'detail': str(detail) if detail is not None else 'Error', 'code': code}
        if getattr(exc, 'wait', None):
            response.data['retry_after'] = int(exc.wait) + 1
    return response


def not_found(request, exception=None):
    return JsonResponse({'detail': 'Not found', 'code': 'not_found'}, status=404)


def server_error(request):
    return JsonResponse({'detail': 'Server error', 'code': 'server_error'}, status=500)
