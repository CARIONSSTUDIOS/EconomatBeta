from django.conf import settings
from django.db import models


class MovementType(models.TextChoices):
    ENTRY = 'entry', 'Entry'
    KITCHEN_EXIT = 'kitchen_exit', 'Kitchen exit'
    LOSS = 'loss', 'Loss'
    DELETION = 'deletion', 'Deletion'
    CORRECTION = 'correction', 'Correction'


class Movement(models.Model):
    """One line of the stock history. Every movement concerns one lot and
    says what the lot held before and after it."""

    type = models.CharField(max_length=20, choices=MovementType.choices)
    article = models.ForeignKey('articles.Article', on_delete=models.PROTECT, related_name='movements')
    batch = models.ForeignKey('batches.Batch', on_delete=models.PROTECT, related_name='movements')
    # Portions moved (0 for a correction of the expiry date alone).
    quantity = models.PositiveIntegerField()
    lot_quantity_before = models.PositiveIntegerField()
    lot_quantity_after = models.PositiveIntegerField()
    note = models.CharField(max_length=255, blank=True, default='')
    # E.g. the expiry date before and after a correction.
    details = models.JSONField(default=dict, blank=True)
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, null=True, blank=True,
                             related_name='movements')
    # The author's name when it happened; blanked by the retention period
    # once that person has left.
    user_name = models.CharField(max_length=100, blank=True, default='')
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'movements'
        ordering = ['-created_at', '-id']
