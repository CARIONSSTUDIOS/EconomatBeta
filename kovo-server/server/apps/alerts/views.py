from rest_framework.response import Response

from apps.accounts.permissions import user_has_any_permission
from apps.common.errors import KovoError
from apps.common.views import KovoView
from .engine import priority_rank
from .models import Alert, AlertKind


def alert_json(alert):
    lot = alert.batch
    return {
        'id': alert.id,
        'kind': alert.kind,
        'priority': alert.priority,
        'article': {'id': alert.article_id, 'name': alert.article.name},
        'lot': {'id': lot.id, 'code': lot.code,
                'expiry_date': lot.expiry_date.isoformat() if lot.expiry_date else None} if lot else None,
        'params': alert.params,
        'read': alert.read,
        'created_at': alert.created_at.isoformat(),
    }


def visible_alerts(user):
    alerts = Alert.objects.select_related('article', 'batch')
    # A price suggestion shows prices.
    if not user_has_any_permission(user, ['view_prices']):
        alerts = alerts.exclude(kind=AlertKind.PRICE_CHANGE)
    return alerts


class AlertListView(KovoView):
    """Current alerts, most urgent first. `?unread=1` for the unread ones."""

    def get(self, request):
        alerts = visible_alerts(request.user)
        if request.query_params.get('unread') == '1':
            alerts = alerts.filter(read=False)
        rows = sorted(alerts, key=lambda a: (priority_rank(a.priority), a.article.name.lower(), a.id))
        return Response([alert_json(a) for a in rows])


class AlertReadView(KovoView):
    def post(self, request, pk):
        alert = visible_alerts(request.user).filter(pk=pk).first()
        if alert is None:
            raise KovoError('not_found', 'Alert not found', status=404)
        alert.read = True
        alert.save(update_fields=['read', 'updated_at'])
        return Response(alert_json(alert))


class AlertReadAllView(KovoView):
    def post(self, request):
        count = visible_alerts(request.user).filter(read=False).update(read=True)
        return Response({'marked': count})
