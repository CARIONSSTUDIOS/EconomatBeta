from datetime import timedelta

from django.db.models import Q
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission, user_has_any_permission
from apps.articles.stock import lot_json
from apps.batches.services import record_exit
from apps.common.errors import KovoError
from apps.common.idempotency import idempotent
from apps.common.paging import paginate
from apps.common.parsing import to_date, to_int, to_text
from apps.common.views import KovoView
from apps.system.clock import local_today, start_of_local_day
from .models import Movement, MovementType
from .serializers import history_row, movement_json

# Only these are sent by the kitchen. Entries come from deliveries,
# corrections and deletions from their own routes.
RECORDABLE = (MovementType.KITCHEN_EXIT, MovementType.LOSS)


class MovementListCreateView(KovoView):
    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), HasAnyAppPermission('edit_stock')]
        return [IsAuthenticated(), HasAnyAppPermission('view_history')]

    def get(self, request):
        """The history, newest first, a page at a time. Filters: type, article,
        lot, user, from, to (local dates), q (product, lot, note, author)."""
        params = request.query_params
        movements = Movement.objects.select_related('article', 'batch')
        if params.get('type'):
            movements = movements.filter(type__in=params['type'].split(','))
        for field in ('article', 'lot', 'user'):
            if params.get(field):
                key = 'batch_id' if field == 'lot' else f'{field}_id'
                movements = movements.filter(**{key: to_int(params[field], field)})
        start = to_date(params.get('from'), 'from', required=False)
        end = to_date(params.get('to'), 'to', required=False)
        if start:
            movements = movements.filter(created_at__gte=start_of_local_day(start))
        if end:
            movements = movements.filter(created_at__lt=start_of_local_day(end + timedelta(days=1)))
        if params.get('q'):
            text = params['q'].strip()[:100]
            movements = movements.filter(Q(article__name__icontains=text) | Q(batch__code__icontains=text)
                                         | Q(note__icontains=text) | Q(user_name__icontains=text))
        return Response(paginate(request, movements, lambda rows: [history_row(m) for m in rows]))

    @idempotent
    def post(self, request):
        """A kitchen exit or a loss from one lot. Send an Idempotency-Key: a
        repeat (double tap, retry, offline queue) is then never counted twice."""
        kind = request.data.get('type')
        if kind not in RECORDABLE:
            raise KovoError('field_invalid', 'type must be kitchen_exit or loss', field='type')
        lot_id = to_int(request.data.get('lot'), 'lot', minimum=1)
        quantity = to_int(request.data.get('quantity'), 'quantity', minimum=1, maximum=100_000)
        note = to_text(request.data.get('note'), 'note', 255, required=False)
        movement, lot = record_exit(request.user, lot_id, kind, quantity, note)
        with_price = user_has_any_permission(request.user, ['view_prices'])
        return Response({'movement': movement_json(movement), 'lot': lot_json(lot, local_today(), with_price)},
                        status=status.HTTP_201_CREATED)
