from django.conf import settings
from django.core.serializers.json import DjangoJSONEncoder
from django.db import models


class IdempotencyRecord(models.Model):
    """The first successful answer to a write sent with an Idempotency-Key.

    A repeat of the same key gets this answer back instead of writing twice
    (see idempotency.py). Kept 7 days, then removed by the scheduled jobs.
    """

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='+')
    key = models.CharField(max_length=64)
    scope = models.CharField(max_length=120)
    status_code = models.PositiveSmallIntegerField()
    body = models.JSONField(encoder=DjangoJSONEncoder)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'idempotency_records'
        constraints = [models.UniqueConstraint(fields=['user', 'key'], name='idempotency_user_key')]


class Tombstone(models.Model):
    """"This row was deleted": lets a device that syncs with `changed_since`
    drop it too. Kept 30 days; an older device starts a full sync."""

    kind = models.CharField(max_length=20)
    object_id = models.BigIntegerField()
    deleted_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'tombstones'


def record_deletion(kind, object_id):
    Tombstone.objects.create(kind=kind, object_id=object_id)
