from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission, require_any, user_has_any_permission
from apps.articles.models import Article
from apps.articles.stock import article_json, lot_json, open_lots_by_article, stock_rows
from apps.common.errors import KovoError
from apps.common.idempotency import idempotent
from apps.common.paging import paginate
from apps.common.parsing import to_date, to_int, to_text
from apps.common.views import KovoView
from apps.locations.models import StorageLocation
from apps.locations.views import location_contents, location_json
from apps.movements.serializers import movement_json
from apps.system.clock import local_today
from . import rules, scan
from .models import Batch
from .services import correct_lot, delete_lot, exit_decision


def _prices(request):
    return user_has_any_permission(request.user, ['view_prices'])


class BatchListView(KovoView):
    """Lots, newest first. Filters: article, include_closed=1 (used up and
    deleted lots too)."""

    def get(self, request):
        lots = Batch.objects.order_by('-received_at', '-id')
        if request.query_params.get('include_closed') != '1':
            lots = lots.filter(deleted_at__isnull=True, quantity__gt=0)
        if request.query_params.get('article'):
            lots = lots.filter(article_id=to_int(request.query_params['article'], 'article'))
        today, with_price = local_today(), _prices(request)
        return Response(paginate(request, lots, lambda rows: [lot_json(lot, today, with_price) for lot in rows]))


def _get_lot(pk):
    lot = Batch.objects.select_related('article__category').filter(pk=pk).first()
    if lot is None:
        raise KovoError('not_found', 'Lot does not exist', status=404)
    return lot


class BatchDetailView(KovoView):
    def get_permissions(self):
        if self.request.method == 'DELETE':
            return [IsAuthenticated(), HasAnyAppPermission('edit_lots')]
        return [IsAuthenticated()]

    def get(self, request, pk):
        return Response(lot_json(_get_lot(pk), local_today(), _prices(request)))

    @idempotent
    def delete(self, request, pk):
        note = to_text(request.data.get('note'), 'note', 255, required=False) if request.data else ''
        movement = delete_lot(request.user, pk, note)
        return Response({'deleted': True, 'movement': movement_json(movement)})


class BatchCorrectView(KovoView):
    """A correction after counting, or a new expiry date. The right needed
    depends on what's corrected."""

    @idempotent
    def post(self, request, pk):
        data = request.data
        quantity = None
        if 'quantity' in data:
            require_any(request.user, 'edit_stock', 'edit_lots')
            quantity = to_int(data['quantity'], 'quantity', minimum=0, maximum=1_000_000)
        change_expiry = 'expiry_date' in data
        expiry = None
        if change_expiry:
            require_any(request.user, 'edit_expiration_dates', 'edit_lots')
            expiry = to_date(data['expiry_date'], 'expiry_date', required=False)
        if quantity is None and not change_expiry:
            raise KovoError('nothing_to_change', 'Send quantity and/or expiry_date')
        note = to_text(data.get('note'), 'note', 255, required=False)
        movement, lot = correct_lot(request.user, pk, quantity, expiry, change_expiry, note)
        return Response({'lot': lot_json(lot, local_today(), _prices(request)), 'movement': movement_json(movement)})


class BatchDecisionView(KovoView):
    """May `?quantity=` portions leave this lot for the kitchen now?"""

    def get(self, request, pk):
        quantity = to_int(request.query_params.get('quantity'), 'quantity', minimum=1, required=False, default=1)
        lot = _get_lot(pk)
        if lot.deleted_at is not None:
            return Response({'allowed': False, 'code': 'lot_deleted'})
        return Response(exit_decision(lot, quantity, local_today()))


def _suggestions(today, exclude_id=None):
    """"Scan next": up to 4 products to check, the most urgent first."""
    rows = stock_rows(Article.objects.select_related('category').exclude(pk=exclude_id), today)
    wanted = [row for row in rows if row[2] in (rules.CRITICAL, rules.LOW_STOCK)
              or sum(lot.quantity for lot in row[1]) <= row[0].min_threshold]
    wanted.sort(key=lambda row: (rules.PRODUCT_STATUS_ORDER[row[2]], sum(lot.quantity for lot in row[1])))
    return [article_json(a, lots, today) for a, lots, _ in wanted[:4]]


class ScanView(KovoView):
    """Resolves a scanned value: a lot (with the server's decision for an exit
    of `quantity`), a storage location (with what it holds), a label from
    another restaurant, or nothing known."""

    def post(self, request):
        kind, code = scan.parse(request.data.get('value'))
        quantity = to_int(request.data.get('quantity'), 'quantity', minimum=1, required=False, default=1)
        today = local_today()
        if kind == 'other_restaurant':
            return Response({'kind': 'other_restaurant', 'restaurant': code})
        if kind in ('lot', 'any'):
            lot = Batch.objects.select_related('article__category').filter(code=code).first()
            if lot is None and kind == 'lot' and code.isdigit():
                # Old labels of lots that had no code carry the lot's number.
                lot = Batch.objects.select_related('article__category').filter(pk=int(code)).first()
            if lot is not None:
                article = lot.article
                open_lots = open_lots_by_article([article.id]).get(article.id, [])
                if lot.deleted_at is not None:
                    decision = {'allowed': False, 'code': 'lot_deleted'}
                else:
                    decision = exit_decision(lot, quantity, today)
                return Response({
                    'kind': 'lot',
                    'lot': lot_json(lot, today, _prices(request)),
                    'product': article_json(article, open_lots, today),
                    'decision': decision,
                    'suggestions': _suggestions(today, exclude_id=article.id),
                })
        if kind in ('location', 'any'):
            location = StorageLocation.objects.filter(code=code).first()
            if location is not None:
                return Response({'kind': 'location', 'location': location_json(location),
                                 'contents': location_contents(location, today)})
        return Response({'kind': 'unknown', 'value': code[:80], 'suggestions': _suggestions(today)})
