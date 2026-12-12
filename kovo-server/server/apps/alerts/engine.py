"""Works out which alerts apply now, from the stock rules (the web's
generateStockAlerts, moved to the server).

Called for the products a change touched, right after the change, and for
everything by the scheduled jobs every 15 minutes, so that alerts follow the
calendar too (a lot that expires overnight).
"""
from django.db import IntegrityError, transaction

from apps.articles.models import Article
from apps.articles.stock import open_lots_by_article, status_of
from apps.batches import rules
from apps.batches.models import Batch
from apps.system.clock import local_today
from .models import Alert, AlertKind, AlertPriority


def _first_useful_lot(open_lots, today):
    usable = [lot for lot in open_lots if not rules.is_expired(lot.expiry_date, today)]
    return min(usable, key=lambda lot: (lot.expiry_date is None, lot.expiry_date, lot.id), default=None)


def _price_alert(article, priced_lots):
    """Several active suppliers, different prices: suggest the best one.
    Compares each supplier's latest price."""
    latest = {}
    for lot in sorted(priced_lots, key=lambda lot: (lot.received_at, lot.id), reverse=True):
        latest.setdefault(lot.supplier_id, lot)
    if len(latest) < 2 or len({lot.purchase_price for lot in latest.values()}) == 1:
        return None
    newest = max(latest.values(), key=lambda lot: (lot.received_at, lot.id))
    best = min(latest.values(), key=lambda lot: (lot.purchase_price, -lot.id))
    return {
        'key': f'price_change:{article.id}', 'kind': AlertKind.PRICE_CHANGE, 'priority': AlertPriority.SUGGESTION,
        'article': article, 'batch': newest,
        'params': {
            'latest': {'supplier': newest.supplier_id, 'supplier_name': newest.supplier.name,
                       'unit_price': str(newest.purchase_price)},
            'best': {'supplier': best.supplier_id, 'supplier_name': best.supplier.name,
                     'unit_price': str(best.purchase_price)},
        },
    }


def desired_alerts(article_ids=None, today=None):
    today = today or local_today()
    articles = Article.objects.select_related('category')
    if article_ids is not None:
        articles = articles.filter(id__in=list(article_ids))
    articles = list(articles)
    lots = open_lots_by_article(a.id for a in articles)
    priced = {}
    for lot in (Batch.objects.filter(article_id__in=[a.id for a in articles], purchase_price__gt=0,
                                     supplier__is_active=True).select_related('supplier')):
        priced.setdefault(lot.article_id, []).append(lot)

    alerts = []
    for article in articles:
        open_lots = lots.get(article.id, [])
        total = sum(lot.quantity for lot in open_lots)
        status = status_of(article, open_lots, today)
        useful = _first_useful_lot(open_lots, today)
        if status == rules.CRITICAL:
            alerts.append({
                'key': f'critical_stock:{article.id}', 'kind': AlertKind.CRITICAL_STOCK,
                'priority': AlertPriority.BLOCKING if total == 0 else AlertPriority.URGENT,
                'article': article, 'batch': useful,
                'params': {'quantity': total, 'critical_threshold': article.category.critical_threshold},
            })
        elif status == rules.LOW_STOCK:
            alerts.append({
                'key': f'low_stock:{article.id}', 'kind': AlertKind.LOW_STOCK, 'priority': AlertPriority.ATTENTION,
                'article': article, 'batch': useful,
                'params': {'quantity': total, 'threshold': article.min_threshold},
            })
        for lot in open_lots:
            if rules.is_expired(lot.expiry_date, today):
                alerts.append({
                    'key': f'expired:{lot.id}', 'kind': AlertKind.EXPIRED, 'priority': AlertPriority.BLOCKING,
                    'article': article, 'batch': lot,
                    'params': {'expiry_date': lot.expiry_date.isoformat(), 'quantity': lot.quantity},
                })
                continue
            left = rules.days_left(lot.expiry_date, today)
            if left is not None and 0 <= left <= article.category.soon_expires_days:
                alerts.append({
                    'key': f'expiring_soon:{lot.id}', 'kind': AlertKind.EXPIRING_SOON,
                    'priority': AlertPriority.URGENT if left <= 1 else AlertPriority.ATTENTION,
                    'article': article, 'batch': lot,
                    'params': {'expiry_date': lot.expiry_date.isoformat(), 'days_left': left,
                               'quantity': lot.quantity, 'fefo': article.category.mode == rules.FEFO_MODE},
                })
        price = _price_alert(article, priced.get(article.id, []))
        if price:
            alerts.append(price)
    return alerts


def refresh_alerts(article_ids=None, today=None):
    """Makes the stored alerts match what applies now, for these products (or
    all). Returns how many were added and removed."""
    if article_ids is not None:
        article_ids = list(article_ids)
    desired = {alert['key']: alert for alert in desired_alerts(article_ids, today)}
    with transaction.atomic():
        existing = Alert.objects.select_for_update()
        if article_ids is not None:
            existing = existing.filter(article_id__in=list(article_ids))
        existing = {alert.key: alert for alert in existing}
        stale = [alert.pk for key, alert in existing.items() if key not in desired]
        Alert.objects.filter(pk__in=stale).delete()
        added = 0
        for key, wanted in desired.items():
            alert = existing.get(key)
            batch_id = wanted['batch'].id if wanted['batch'] else None
            if alert is None:
                # Another change to the same product, committing at the same
                # moment, may create this alert first (`key` is unique). Its
                # row is kept; the savepoint keeps this request's own writes.
                try:
                    with transaction.atomic():
                        Alert.objects.create(key=key, kind=wanted['kind'], priority=wanted['priority'],
                                             article=wanted['article'], batch_id=batch_id, params=wanted['params'])
                    added += 1
                except IntegrityError:
                    if not Alert.objects.filter(key=key).exists():
                        raise
            elif (alert.priority, alert.batch_id, alert.params) != (wanted['priority'], batch_id, wanted['params']):
                # Gets more urgent: shown again as unread.
                more_urgent = priority_rank(wanted['priority']) < priority_rank(alert.priority)
                alert.priority, alert.batch_id, alert.params = wanted['priority'], batch_id, wanted['params']
                alert.read = alert.read and not more_urgent
                alert.save()
    return added, len(stale)


_PRIORITY_RANK = {AlertPriority.BLOCKING: 0, AlertPriority.URGENT: 1, AlertPriority.ATTENTION: 2,
                  AlertPriority.SUGGESTION: 3}


def priority_rank(priority):
    return _PRIORITY_RANK.get(priority, 9)