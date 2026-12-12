from datetime import timedelta

from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone

from apps.accounts.models import User, UserStatus
from apps.alerts.engine import refresh_alerts
from apps.common.models import IdempotencyRecord, Tombstone
from apps.deliveries.models import Delivery
from apps.movements.models import Movement
from apps.system.models import AuditEntry, RestaurantSettings

IDEMPOTENCY_DAYS = 7
TOMBSTONE_DAYS = 30


def apply_retention(now):
    """Someone who left stays named in the history for the restaurant's
    retention period (Settings), then their name is removed everywhere."""
    days = RestaurantSettings.load().history_retention_days
    due = User.objects.filter(status=UserStatus.DELETED, anonymized=False, deleted_at__lt=now - timedelta(days=days))
    count = 0
    for user in due:
        with transaction.atomic():
            Movement.objects.filter(user=user).update(user_name='')
            Delivery.objects.filter(validated_by=user).update(validated_by_name='')
            AuditEntry.objects.filter(actor_id=user.pk).update(actor_name='')
            AuditEntry.objects.filter(target_type='user', target_id=str(user.pk)).update(target_label='')
            user.name = ''
            user.anonymized = True
            user.save(update_fields=['name', 'anonymized'])
            count += 1
    return count


# The scheduler runs this every 15 minutes (batch 2):
#   python manage.py run_jobs
class Command(BaseCommand):
    help = 'Scheduled jobs: refresh alerts, apply the retention period, remove old records.'

    def add_arguments(self, parser):
        parser.add_argument('--only', choices=['alerts', 'retention', 'cleanup'])

    def handle(self, *args, **options):
        only = options.get('only')
        now = timezone.now()
        if only in (None, 'alerts'):
            added, removed = refresh_alerts()
            self.stdout.write(f'Alerts: {added} new, {removed} gone.')
        if only in (None, 'retention'):
            self.stdout.write(f'Retention: {apply_retention(now)} name(s) removed.')
        if only in (None, 'cleanup'):
            keys = IdempotencyRecord.objects.filter(created_at__lt=now - timedelta(days=IDEMPOTENCY_DAYS)).delete()[0]
            marks = Tombstone.objects.filter(deleted_at__lt=now - timedelta(days=TOMBSTONE_DAYS)).delete()[0]
            self.stdout.write(f'Cleanup: {keys} repeat key(s), {marks} deletion mark(s).')
