import re
from functools import wraps

from django.db import IntegrityError, transaction
from rest_framework.response import Response

from .errors import KovoError
from .models import IdempotencyRecord

_KEY = re.compile(r'^[A-Za-z0-9_-]{8,64}$')


def idempotent(method):
    """Makes a write safe to send again with the same `Idempotency-Key` header.

    The first success is stored with the write, in the same transaction. A
    repeat of that key (a double tap, a retry on weak Wi-Fi, the offline queue
    sending again) gets the same answer back, marked `Idempotent-Replay`,
    instead of recording the exit twice. Refusals aren't stored: a repeat is
    checked again against the rules of that moment.
    """

    @wraps(method)
    def wrapper(view, request, *args, **kwargs):
        key = request.headers.get('Idempotency-Key')
        if key is None:
            return method(view, request, *args, **kwargs)
        if not _KEY.match(key):
            raise KovoError('idempotency_key_invalid', 'Idempotency-Key must be 8 to 64 letters, digits, - or _')
        scope = f'{request.method} {request.path}'
        try:
            with transaction.atomic():
                stored = IdempotencyRecord.objects.filter(user=request.user, key=key).first()
                if stored is not None:
                    return _replay(stored, scope)
                response = method(view, request, *args, **kwargs)
                if 200 <= response.status_code < 300:
                    IdempotencyRecord.objects.create(
                        user=request.user, key=key, scope=scope,
                        status_code=response.status_code, body=response.data,
                    )
                return response
        except IntegrityError:
            # The same key arrived twice at the same moment: the other one won
            # and this one's writes were rolled back. Answer what it answered.
            stored = IdempotencyRecord.objects.filter(user=request.user, key=key).first()
            if stored is None:
                raise
            return _replay(stored, scope)

    return wrapper


def _replay(stored, scope):
    if stored.scope != scope:
        raise KovoError('idempotency_key_reused', 'This Idempotency-Key was used for another request', status=422)
    response = Response(stored.body, status=stored.status_code)
    response['Idempotent-Replay'] = 'true'
    return response
