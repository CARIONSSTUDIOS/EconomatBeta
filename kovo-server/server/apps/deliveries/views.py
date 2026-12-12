from collections import defaultdict
from datetime import timedelta
from decimal import Decimal

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import any_of, user_has_any_permission
from apps.articles.stock import lot_json
from apps.batches.models import Batch
from apps.common.errors import KovoError
from apps.common.idempotency import idempotent
from apps.common.paging import paginate
from apps.common.parsing import to_date, to_int
from apps.common.views import KovoView
from apps.system.clock import local_today
from .models import Delivery
from .services import create_delivery, generated_codes


def delivery_json(delivery, today, with_price, with_lots=True):
    data = {
        'id': delivery.id,
        'reference': delivery.reference,
        'supplier': delivery.supplier_id,
        'supplier_name': delivery.supplier.name,
        'delivered_at': delivery.delivered_at.isoformat(),
        'note': delivery.note,
        'validated_by': {'id': delivery.validated_by_id, 'name': delivery.validated_by_name},
        'created_at': delivery.created_at.isoformat(),
    }
    if with_lots:
        lots = sorted(delivery.lots.all(), key=lambda lot: lot.id)
        data['lots'] = [{**lot_json(lot, today, with_price), 'article_name': lot.article.name} for lot in lots]
        if with_price:
            data['total'] = str(sum((lot.initial_quantity * lot.purchase_price for lot in lots), Decimal(0)))
    return data


def _prices(request):
    return user_has_any_permission(request.user, ['view_prices'])


class DeliveryListCreateView(KovoView):
    permission_classes = [IsAuthenticated, any_of('validate_deliveries')]

    def get(self, request):
        """Deliveries, newest first. Filters: from, to (delivery dates), supplier."""
        params = request.query_params
        deliveries = Delivery.objects.select_related('supplier').prefetch_related('lots__article')
        start = to_date(params.get('from'), 'from', required=False)
        end = to_date(params.get('to'), 'to', required=False)
        if start:
            deliveries = deliveries.filter(delivered_at__gte=start)
        if end:
            deliveries = deliveries.filter(delivered_at__lte=end)
        if params.get('supplier'):
            deliveries = deliveries.filter(supplier_id=to_int(params['supplier'], 'supplier'))
        today, with_price = local_today(), _prices(request)
        return Response(paginate(request, deliveries,
                                 lambda rows: [delivery_json(d, today, with_price) for d in rows], default_size=20))

    @idempotent
    def post(self, request):
        delivery, changes = create_delivery(request.user, request.data)
        delivery = Delivery.objects.select_related('supplier').prefetch_related('lots__article').get(pk=delivery.pk)
        return Response({**delivery_json(delivery, local_today(), _prices(request)), 'changes': changes},
                        status=status.HTTP_201_CREATED)


class DeliveryDetailView(KovoView):
    permission_classes = [IsAuthenticated, any_of('validate_deliveries')]

    def get(self, request, pk):
        delivery = Delivery.objects.select_related('supplier').prefetch_related('lots__article').filter(pk=pk).first()
        if delivery is None:
            raise KovoError('not_found', 'Delivery does not exist', status=404)
        return Response(delivery_json(delivery, local_today(), _prices(request)))


class DeliveryCodesView(KovoView):
    """A new reference and `lots` lot codes for the delivery form to pre-fill."""

    permission_classes = [IsAuthenticated, any_of('validate_deliveries')]

    def post(self, request):
        lots = to_int(request.data.get('lots'), 'lots', minimum=0, maximum=200, required=False, default=1)
        return Response(generated_codes(lots))


class PriceHintView(KovoView):
    """The last price paid to this supplier for this product: shown as a hint
    the user accepts, never filled in by itself (§7 of the plan)."""

    permission_classes = [IsAuthenticated, any_of('view_prices')]

    def get(self, request):
        article = to_int(request.query_params.get('article'), 'article', minimum=1)
        supplier = to_int(request.query_params.get('supplier'), 'supplier', minimum=1)
        lot = (Batch.objects.filter(article_id=article, supplier_id=supplier, purchase_price__gt=0)
               .select_related('delivery').order_by('-received_at', '-id').first())
        if lot is None:
            return Response({'unit_price': None})
        return Response({'unit_price': str(lot.purchase_price), 'received_at': lot.received_at.isoformat(),
                         'delivery': lot.delivery.reference if lot.delivery else None})


class PurchaseListView(KovoView):
    """Inventory: what was bought over a period (every lot received, used up
    or not), with totals by supplier and category. Filters: from, to (default:
    the last 30 days), supplier, category, article. A lot of 0 portions was
    never bought: the web migration's "lot unknown" (LOTS-SUPPRIMES-...)."""

    permission_classes = [IsAuthenticated, any_of('view_prices')]

    def get(self, request):
        params = request.query_params
        today = local_today()
        end = to_date(params.get('to'), 'to', required=False) or today
        start = to_date(params.get('from'), 'from', required=False) or end - timedelta(days=29)
        if start > end:
            raise KovoError('field_invalid', 'from is after to', field='from')
        lots = (Batch.objects.filter(received_at__gte=start, received_at__lte=end, initial_quantity__gt=0)
                .select_related('article__category', 'supplier', 'delivery').order_by('-received_at', '-id'))
        for field, key in (('supplier', 'supplier_id'), ('category', 'article__category_id'), ('article', 'article_id')):
            if params.get(field):
                lots = lots.filter(**{key: to_int(params[field], field)})

        by_supplier, by_category = defaultdict(Decimal), defaultdict(Decimal)
        names = {}
        total = Decimal(0)
        for lot in lots:
            amount = lot.initial_quantity * lot.purchase_price
            total += amount
            supplier_key = lot.supplier_id or 0
            by_supplier[supplier_key] += amount
            names[('supplier', supplier_key)] = lot.supplier.name if lot.supplier else ''
            by_category[lot.article.category_id] += amount
            names[('category', lot.article.category_id)] = lot.article.category.name

        def row(lot):
            return {
                **lot_json(lot, today, True),
                'article_name': lot.article.name,
                'category': lot.article.category_id,
                'supplier_name': lot.supplier.name if lot.supplier else '',
                'delivery_reference': lot.delivery.reference if lot.delivery else '',
                'amount': str(lot.initial_quantity * lot.purchase_price),
            }

        page = paginate(request, lots, lambda rows: [row(lot) for lot in rows])
        return Response({
            **page,
            'from': start.isoformat(),
            'to': end.isoformat(),
            'total': str(total),
            'by_supplier': [{'supplier': k or None, 'name': names[('supplier', k)], 'amount': str(v)}
                            for k, v in sorted(by_supplier.items(), key=lambda item: -item[1])],
            'by_category': [{'category': k, 'name': names[('category', k)], 'amount': str(v)}
                            for k, v in sorted(by_category.items(), key=lambda item: -item[1])],
        })


class PriceHistoryView(KovoView):
    """One product's prices: each supplier's latest, lowest and highest, and
    the last 30 priced lots."""

    permission_classes = [IsAuthenticated, any_of('view_prices')]

    def get(self, request):
        article = to_int(request.query_params.get('article'), 'article', minimum=1)
        lots = list(Batch.objects.filter(article_id=article, purchase_price__gt=0)
                    .select_related('supplier').order_by('-received_at', '-id'))
        suppliers = {}
        for lot in lots:
            entry = suppliers.setdefault(lot.supplier_id, {
                'supplier': lot.supplier_id, 'name': lot.supplier.name if lot.supplier else '',
                'active': bool(lot.supplier and lot.supplier.is_active),
                'latest': str(lot.purchase_price), 'latest_at': lot.received_at.isoformat(),
                'lowest': lot.purchase_price, 'highest': lot.purchase_price, 'lots': 0,
            })
            entry['lowest'] = min(entry['lowest'], lot.purchase_price)
            entry['highest'] = max(entry['highest'], lot.purchase_price)
            entry['lots'] += 1
        for entry in suppliers.values():
            entry['lowest'], entry['highest'] = str(entry['lowest']), str(entry['highest'])
        return Response({
            'article': article,
            'suppliers': sorted(suppliers.values(), key=lambda e: Decimal(e['latest'])),
            'history': [{'lot': lot.id, 'code': lot.code, 'supplier': lot.supplier_id,
                         'unit_price': str(lot.purchase_price), 'received_at': lot.received_at.isoformat()}
                        for lot in lots[:30]],
        })
