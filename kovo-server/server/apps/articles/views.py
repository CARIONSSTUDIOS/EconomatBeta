from datetime import timedelta

from django.db import transaction
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission, user_has_any_permission
from apps.alerts.engine import refresh_alerts
from apps.alerts.models import Alert, AlertKind
from apps.batches import rules
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.categories.views import category_json
from apps.common.errors import KovoError
from apps.common.models import Tombstone, record_deletion
from apps.common.parsing import to_datetime, to_int, to_text
from apps.common.views import KovoView
from apps.locations.models import StorageLocation
from apps.locations.views import location_json
from apps.suppliers.models import Supplier
from apps.suppliers.views import supplier_json
from apps.system.clock import local_today
from apps.system.models import RestaurantSettings
from .models import Article
from .stock import article_json, lot_json, open_lots_by_article, stock_rows


def _articles():
    return Article.objects.select_related('category').order_by('name', 'id')


def apply_article(article, data, creating):
    if creating or 'name' in data:
        name = to_text(data.get('name'), 'name', 100)
        existing = Article.objects.filter(name__iexact=name).exclude(pk=article.pk).first()
        if existing is not None:
            raise KovoError('name_taken', 'A product already has this name', field='name', product=existing.id)
        article.name = name
    if creating or 'category' in data:
        category = Category.objects.filter(pk=to_int(data.get('category'), 'category', minimum=1)).first()
        if category is None:
            raise KovoError('category_unknown', 'Category does not exist', field='category')
        article.category = category
    if 'unit' in data:
        article.unit = to_text(data['unit'], 'unit', 20)
    if 'min_threshold' in data:
        article.min_threshold = to_int(data['min_threshold'], 'min_threshold', minimum=0, maximum=1_000_000)
    elif creating:
        article.min_threshold = article.category.default_threshold
    if 'storage_location' in data:
        location_id = to_int(data['storage_location'], 'storage_location', minimum=1, required=False)
        location = StorageLocation.objects.filter(pk=location_id).first() if location_id else None
        if location_id and location is None:
            raise KovoError('location_unknown', 'Location does not exist', field='storage_location')
        article.storage_location = location


class ArticleListCreateView(KovoView):
    """Products with their stock and status. Filters: q, category, status,
    location."""

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), HasAnyAppPermission('edit_stock', 'validate_deliveries')]
        return [IsAuthenticated()]

    def get(self, request):
        articles = _articles()
        params = request.query_params
        if params.get('q'):
            articles = articles.filter(name__icontains=params['q'].strip()[:100])
        if params.get('category'):
            articles = articles.filter(category_id=to_int(params['category'], 'category'))
        if params.get('location'):
            articles = articles.filter(storage_location_id=to_int(params['location'], 'location'))
        today = local_today()
        rows = stock_rows(articles, today)
        if params.get('status'):
            rows = [row for row in rows if row[2] == params['status']]
        return Response({'today': today.isoformat(), 'results': [article_json(a, lots, today) for a, lots, _ in rows]})

    def post(self, request):
        article = Article()
        apply_article(article, request.data, creating=True)
        with transaction.atomic():
            article.save()
            refresh_alerts([article.id])
        return Response(article_json(article, [], local_today()), status=status.HTTP_201_CREATED)


class ArticleDetailView(KovoView):
    def get_permissions(self):
        if self.request.method == 'DELETE':
            return [IsAuthenticated(), HasAnyAppPermission('edit_stock')]
        if self.request.method == 'PATCH':
            return [IsAuthenticated(), HasAnyAppPermission('edit_stock', 'edit_thresholds')]
        return [IsAuthenticated()]

    def _get(self, pk):
        article = _articles().filter(pk=pk).first()
        if article is None:
            raise KovoError('not_found', 'Product does not exist', status=404)
        return article

    def get(self, request, pk):
        """The product sheet: the product and its open lots, earliest expiry first."""
        article = self._get(pk)
        today = local_today()
        lots = open_lots_by_article([article.id]).get(article.id, [])
        with_price = user_has_any_permission(request.user, ['view_prices'])
        return Response({**article_json(article, lots, today),
                         'lots': [lot_json(lot, today, with_price) for lot in lots]})

    def patch(self, request, pk):
        article = self._get(pk)
        apply_article(article, request.data, creating=False)
        with transaction.atomic():
            article.save()
            refresh_alerts([article.id])
        today = local_today()
        return Response(article_json(article, open_lots_by_article([article.id]).get(article.id, []), today))

    def delete(self, request, pk):
        """Only a product that never had a lot: otherwise its history would lose it."""
        article = self._get(pk)
        if article.batches.exists():
            raise KovoError('product_has_history', 'This product has lots in its history')
        with transaction.atomic():
            article.delete()
            record_deletion('article', pk)
        return Response(status=status.HTTP_204_NO_CONTENT)


class StockSummaryView(KovoView):
    """The dashboard, in one small answer instead of every list (review R1)."""

    def get(self, request):
        today = local_today()
        rows = stock_rows(_articles(), today)
        counts = {name: 0 for name in rules.PRODUCT_STATUS_ORDER}
        for _, _, product_status in rows:
            counts[product_status] += 1
        urgent = sorted(
            (row for row in rows if row[2] != rules.STABLE),
            key=lambda row: (rules.PRODUCT_STATUS_ORDER[row[2]], sum(lot.quantity for lot in row[1]),
                             row[0].name.lower()),
        )[:5]
        soon = Batch.objects.filter(deleted_at__isnull=True, quantity__gt=0,
                                    expiry_date__gte=today, expiry_date__lte=today + timedelta(days=1))
        alerts = Alert.objects.filter(read=False)
        if not user_has_any_permission(request.user, ['view_prices']):
            alerts = alerts.exclude(kind=AlertKind.PRICE_CHANGE)
        return Response({
            'today': today.isoformat(),
            'products': len(rows),
            'by_status': counts,
            'expiring_today': soon.filter(expiry_date=today).count(),
            'expiring_tomorrow': soon.filter(expiry_date=today + timedelta(days=1)).count(),
            'unread_alerts': alerts.count(),
            'needs_attention': [article_json(a, lots, today) for a, lots, _ in urgent],
        })


# Kept a little longer than a request takes, so a change that commits while a
# sync is being read is caught by the next one. Devices ignore repeats by id.
SYNC_OVERLAP = timedelta(seconds=30)
TOMBSTONE_DAYS = 30


class SyncView(KovoView):
    """What changed since the device's last sync (`?since=` = the `cursor` it
    got last time). Without `since`, or when it's older than the deletions we
    keep, everything is sent (`full: true`). Lots are open lots, plus any lot
    that changed since (it may have been used up or deleted).

    When `today` changes, statuses change without any row changing: the
    device then recomputes them with its rules, or does a full sync.
    """

    def get(self, request):
        now = timezone.now()
        since_text = request.query_params.get('since')
        since = to_datetime(since_text, 'since') if since_text else None
        replaced = RestaurantSettings.load().data_replaced_at
        full = (since is None or since < now - timedelta(days=TOMBSTONE_DAYS)
                or (replaced is not None and since < replaced))
        today = local_today()
        with_price = user_has_any_permission(request.user, ['view_prices'])
        sees_suppliers = user_has_any_permission(request.user, ['validate_deliveries', 'view_prices'])

        def changed(queryset):
            return queryset if full else queryset.filter(updated_at__gte=since)

        lots = Batch.objects.filter(deleted_at__isnull=True, quantity__gt=0) if full else \
            Batch.objects.filter(updated_at__gte=since)
        lots = list(lots.order_by('id'))
        articles = _articles()
        if not full:
            touched = {lot.article_id for lot in lots}
            articles = articles.filter(updated_at__gte=since) | _articles().filter(id__in=touched)
        rows = stock_rows(articles.distinct(), today)
        deleted = {}
        if not full:
            for kind, object_id in Tombstone.objects.filter(deleted_at__gte=since).values_list('kind', 'object_id'):
                deleted.setdefault(kind, []).append(object_id)
        return Response({
            'cursor': (now - SYNC_OVERLAP).isoformat(),
            'full': full,
            'today': today.isoformat(),
            'categories': [category_json(c) for c in changed(Category.objects.order_by('id'))],
            'suppliers': [supplier_json(s) for s in changed(Supplier.objects.order_by('id'))] if sees_suppliers else [],
            'locations': [location_json(loc) for loc in changed(StorageLocation.objects.order_by('id'))],
            'articles': [article_json(a, open_lots, today) for a, open_lots, _ in rows],
            'lots': [lot_json(lot, today, with_price) for lot in lots],
            'deleted': deleted,
        })
