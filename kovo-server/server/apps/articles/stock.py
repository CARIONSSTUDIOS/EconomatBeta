"""Each product's stock and status, computed from its open lots in one query
for the whole list."""
from collections import defaultdict

from django.conf import settings

from apps.batches import rules
from apps.batches.models import Batch


def open_lots_by_article(article_ids=None):
    lots = Batch.objects.filter(deleted_at__isnull=True, quantity__gt=0)
    if article_ids is not None:
        lots = lots.filter(article_id__in=list(article_ids))
    grouped = defaultdict(list)
    for lot in lots.order_by('expiry_date', 'id'):
        grouped[lot.article_id].append(lot)
    return grouped


def status_of(article, open_lots, today):
    category = article.category
    return rules.product_status(open_lots, article.min_threshold, category.critical_threshold,
                                category.soon_expires_days, today)


def article_json(article, open_lots, today):
    expiry = rules.next_expiry(open_lots, today)
    return {
        'id': article.id,
        'name': article.name,
        'unit': article.unit,
        'category': article.category_id,
        'min_threshold': article.min_threshold,
        'storage_location': article.storage_location_id,
        'quantity': sum(lot.quantity for lot in open_lots),
        'status': status_of(article, open_lots, today),
        'next_expiry': expiry.isoformat() if expiry else None,
        'open_lots': len(open_lots),
        'created_at': article.created_at.isoformat(),
        'updated_at': article.updated_at.isoformat(),
    }


def lot_json(lot, today, with_price):
    data = {
        'id': lot.id,
        'code': lot.code,
        'qr': f'kovo://{settings.KOVO_RESTAURANT_SLUG}/lot/{lot.code}',
        'article': lot.article_id,
        'supplier': lot.supplier_id,
        'delivery': lot.delivery_id,
        'quantity': lot.quantity,
        'initial_quantity': lot.initial_quantity,
        'expiry_date': lot.expiry_date.isoformat() if lot.expiry_date else None,
        'days_left': rules.days_left(lot.expiry_date, today),
        'received_at': lot.received_at.isoformat(),
        'status': rules.lot_status(lot, today),
        'deleted': lot.deleted_at is not None,
        'updated_at': lot.updated_at.isoformat(),
    }
    if with_price:
        data['purchase_price'] = str(lot.purchase_price)
    return data


def stock_rows(articles, today):
    """[(article, its open lots, status)] for every article given."""
    articles = list(articles)
    lots = open_lots_by_article(a.id for a in articles)
    return [(a, lots.get(a.id, []), status_of(a, lots.get(a.id, []), today)) for a in articles]
