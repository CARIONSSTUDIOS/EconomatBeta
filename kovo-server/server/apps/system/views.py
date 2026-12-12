from datetime import timedelta

from django.db import transaction
from django.utils import timezone
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle

from apps.accounts.models import User, UserRole, UserStatus
from apps.accounts.permissions import IsAdmin
from apps.accounts.reauth import confirm_password
from apps.alerts.models import Alert
from apps.articles.models import Article
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.common.models import IdempotencyRecord, Tombstone
from apps.common.paging import paginate
from apps.deliveries.models import Delivery
from apps.locations.models import StorageLocation
from apps.movements.models import Movement
from apps.suppliers.models import Supplier
from apps.common.parsing import to_date, to_text
from apps.common.views import KovoView
from .audit import audit
from .clock import start_of_local_day
from .models import AuditEntry, RestaurantSettings
from .serializers import apply_changes, full_settings, public_settings

SUPPORT_ACCESS_HOURS = 48


class PublicSettingsView(KovoView):
    """Name, language, terms version... for the login screen. No account needed."""

    permission_classes = [AllowAny]
    authentication_classes = []
    terms_exempt = True

    def get(self, request):
        return Response(public_settings(RestaurantSettings.load()))


class SettingsView(KovoView):
    """Everyone signed in reads the settings; only admins change them."""

    def get_permissions(self):
        if self.request.method == 'PATCH':
            return [IsAuthenticated(), IsAdmin()]
        return [IsAuthenticated()]

    def get(self, request):
        return Response(full_settings(RestaurantSettings.load()))

    def patch(self, request):
        with transaction.atomic():
            obj = RestaurantSettings.locked()
            changed = apply_changes(obj, request.data)
            if changed:
                obj.save()
                audit(request.user, 'settings.changed', fields=changed)
        return Response(full_settings(RestaurantSettings.load()))


class SupportAccessView(KovoView):
    """The restaurant lets the platform team look at its data, for 48 hours.

    Outside that window the team only sees technical health. Each support
    session is written to the audit log (manage.py support_session), where
    the restaurant's admins see it.
    """

    permission_classes = [IsAuthenticated, IsAdmin]

    def post(self, request):
        reason = to_text(request.data.get('reason'), 'reason', 200, required=False)
        with transaction.atomic():
            obj = RestaurantSettings.locked()
            obj.support_access_until = timezone.now() + timedelta(hours=SUPPORT_ACCESS_HOURS)
            obj.support_access_reason = reason
            obj.save()
            audit(request.user, 'support.access_opened', until=obj.support_access_until.isoformat(), reason=reason)
        return Response(full_settings(RestaurantSettings.load())['support_access'])

    def delete(self, request):
        with transaction.atomic():
            obj = RestaurantSettings.locked()
            was_open = obj.support_access_open
            obj.support_access_until = None
            obj.support_access_reason = ''
            obj.save()
            if was_open:
                audit(request.user, 'support.access_closed')
        return Response(full_settings(RestaurantSettings.load())['support_access'])


class ResetView(KovoView):
    """"Start fresh": removes all stock data and every account except the
    admins'. Keeps the settings and the audit log (which records the reset).
    Admin only, with the admin's password typed again."""

    permission_classes = [IsAuthenticated, IsAdmin]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'sensitive'

    def post(self, request):
        confirm_password(request, 'Reset')
        with transaction.atomic():
            counts = {}
            for name, model in (('alerts', Alert), ('movements', Movement), ('lots', Batch),
                                ('deliveries', Delivery), ('products', Article), ('categories', Category),
                                ('suppliers', Supplier), ('locations', StorageLocation),
                                ('deletions', Tombstone), ('repeat_keys', IdempotencyRecord)):
                counts[name] = model.objects.all().delete()[0]
            leaving = User.objects.exclude(role=UserRole.ADMIN, status__in=[
                UserStatus.ACTIVE, UserStatus.DISABLED, UserStatus.TO_RESTORE, UserStatus.RESTORED])
            removed = leaving.count()
            leaving.delete()
            admins_kept = User.objects.count()
            obj = RestaurantSettings.locked()
            obj.data_replaced_at = timezone.now()
            obj.save()
            audit(request.user, 'system.reset', removed_users=removed, **counts)
        return Response({'detail': 'Reset done', 'code': 'reset_done', 'removed_users': removed,
                         'admins_kept': admins_kept})


def _audit_row(entry):
    return {
        'id': entry.id,
        'at': entry.at.isoformat(),
        'actor': {'id': entry.actor_id, 'name': entry.actor_name},
        'action': entry.action,
        'target': {'type': entry.target_type, 'id': entry.target_id, 'label': entry.target_label},
        'details': entry.details,
    }


class AuditLogView(KovoView):
    """The audit log, newest first. Filters: action, from, to (local dates)."""

    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        entries = AuditEntry.objects.all()
        action = request.query_params.get('action')
        if action:
            entries = entries.filter(action__startswith=action)
        start = to_date(request.query_params.get('from'), 'from', required=False)
        end = to_date(request.query_params.get('to'), 'to', required=False)
        if start:
            entries = entries.filter(at__gte=start_of_local_day(start))
        if end:
            entries = entries.filter(at__lt=start_of_local_day(end + timedelta(days=1)))
        return Response(paginate(request, entries, lambda rows: [_audit_row(e) for e in rows]))
