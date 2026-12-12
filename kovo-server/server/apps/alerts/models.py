from django.core.serializers.json import DjangoJSONEncoder
from django.db import models


class AlertKind(models.TextChoices):
    CRITICAL_STOCK = 'critical_stock', 'Critical stock'
    LOW_STOCK = 'low_stock', 'Low stock'
    EXPIRED = 'expired', 'Expired'
    EXPIRING_SOON = 'expiring_soon', 'Expiring soon'
    PRICE_CHANGE = 'price_change', 'Price change'


class AlertPriority(models.TextChoices):
    BLOCKING = 'blocking', 'Blocking'
    URGENT = 'urgent', 'Urgent'
    ATTENTION = 'attention', 'Attention'
    SUGGESTION = 'suggestion', 'Suggestion'


class Alert(models.Model):
    """A current alert. Alerts are recomputed from the stock (engine.py)
    after each change and every 15 minutes, never while reading them. One
    that no longer applies disappears; one that stays keeps its "read" mark.
    The apps write the message in their own language from `kind` + `params`.
    """

    # What it's about, e.g. "expired:42": one alert per lot or product and kind.
    key = models.CharField(max_length=80, unique=True)
    kind = models.CharField(max_length=20, choices=AlertKind.choices)
    priority = models.CharField(max_length=20, choices=AlertPriority.choices)
    article = models.ForeignKey('articles.Article', on_delete=models.CASCADE, related_name='alerts')
    batch = models.ForeignKey('batches.Batch', on_delete=models.CASCADE, null=True, blank=True, related_name='alerts')
    params = models.JSONField(default=dict, blank=True, encoder=DjangoJSONEncoder)
    read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'alerts'
