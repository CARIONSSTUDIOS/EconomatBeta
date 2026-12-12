import time

from django.conf import settings as django_settings
from django.core.serializers.json import DjangoJSONEncoder
from django.db import models, transaction
from django.utils import timezone


class CurrencyPosition(models.TextChoices):
    BEFORE = 'before', 'Before the amount'
    AFTER = 'after', 'After the amount'


class Language(models.TextChoices):
    FR = 'fr', 'Français'
    EN = 'en', 'English'


# The web's "4 per page" sheet, kept as the default.
DEFAULT_LABEL_FORMAT = {'preset_id': 'a4-4', 'columns': 2, 'rows': 2, 'margin_mm': 12, 'gutter_mm': 2.6}


class RestaurantSettings(models.Model):
    """The restaurant's settings: one row, edited by admins in Settings.

    The restaurant's identity (id, address) isn't here: it comes from the
    console through the environment, and nobody edits it from the app.
    """

    name = models.CharField(max_length=120)
    currency_code = models.CharField(max_length=3, default='XOF')
    currency_symbol = models.CharField(max_length=8, default='F CFA')
    currency_decimals = models.PositiveSmallIntegerField(default=0)
    currency_position = models.CharField(max_length=6, choices=CurrencyPosition.choices,
                                         default=CurrencyPosition.AFTER)
    time_zone = models.CharField(max_length=64)
    language = models.CharField(max_length=5, choices=Language.choices, default=Language.FR)
    label_format = models.JSONField(default=dict, blank=True)
    # Start of every generated lot code, e.g. LC-261031-7F3K.
    lot_code_prefix = models.CharField(max_length=6, default='L')
    # How long someone who left stays named in the history.
    history_retention_days = models.PositiveIntegerField(default=365)
    # Support access: an admin opens it for 48 hours; it closes by itself.
    support_access_until = models.DateTimeField(null=True, blank=True)
    support_access_reason = models.CharField(max_length=200, blank=True, default='')
    # Last reset or data restore: devices that synced before it start again
    # with a full sync, since the deletions it made aren't listed one by one.
    data_replaced_at = models.DateTimeField(null=True, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'restaurant_settings'

    # Read on nearly every request (the restaurant's "today"), so each worker
    # keeps it a few seconds. A save in this worker is seen at once.
    _cached = None
    _cached_at = 0.0
    CACHE_SECONDS = 10

    @classmethod
    def _defaults(cls):
        return {'name': django_settings.KOVO_RESTAURANT_NAME, 'time_zone': django_settings.KOVO_TIME_ZONE}

    @classmethod
    def load(cls):
        now = time.monotonic()
        if cls._cached is None or now - cls._cached_at > cls.CACHE_SECONDS:
            obj, created = cls.objects.get_or_create(pk=1, defaults=cls._defaults())
            # A row created inside a transaction that may still roll back
            # isn't kept: the cache would point at a row that never existed.
            if created and transaction.get_connection().in_atomic_block:
                return obj
            cls._cached, cls._cached_at = obj, now
        return cls._cached

    @classmethod
    def locked(cls):
        """The row, locked until the end of the current transaction (for an update)."""
        cls.objects.get_or_create(pk=1, defaults=cls._defaults())
        return cls.objects.select_for_update().get(pk=1)

    @classmethod
    def forget(cls):
        cls._cached = None

    def save(self, *args, **kwargs):
        self.pk = 1
        super().save(*args, **kwargs)
        type(self).forget()

    @property
    def effective_label_format(self):
        return {**DEFAULT_LABEL_FORMAT, **(self.label_format or {})}

    @property
    def support_access_open(self):
        return self.support_access_until is not None and self.support_access_until > timezone.now()


class AuditEntry(models.Model):
    """One line of the restaurant's audit log, which its admins can read.

    Append-only: the application never changes or removes a line. The only
    exception is the retention job, which blanks the name of someone who left
    once the restaurant's retention period is over.
    """

    at = models.DateTimeField(default=timezone.now, db_index=True)
    # Not a link to the account: the line must outlive it.
    actor_id = models.BigIntegerField(null=True, blank=True)
    actor_name = models.CharField(max_length=100, blank=True, default='')
    action = models.CharField(max_length=60, db_index=True)
    target_type = models.CharField(max_length=30, blank=True, default='')
    target_id = models.CharField(max_length=40, blank=True, default='')
    target_label = models.CharField(max_length=150, blank=True, default='')
    details = models.JSONField(default=dict, blank=True, encoder=DjangoJSONEncoder)

    class Meta:
        db_table = 'audit_log'
        ordering = ['-at', '-id']

    def save(self, *args, **kwargs):
        if not self._state.adding:
            raise RuntimeError('Audit entries are append-only')
        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):
        raise RuntimeError('Audit entries are append-only')
