from django.conf import settings
from django.db import models


class Delivery(models.Model):
    """A delivery received from a supplier. Its lines are its lots
    (Batch.delivery), each with its portions, price and expiry."""

    reference = models.CharField(max_length=60, unique=True)
    supplier = models.ForeignKey('suppliers.Supplier', on_delete=models.PROTECT, related_name='deliveries')
    delivered_at = models.DateField()
    note = models.CharField(max_length=255, blank=True, default='')
    validated_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, null=True, blank=True,
                                     related_name='deliveries')
    validated_by_name = models.CharField(max_length=100, blank=True, default='')
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'deliveries'
        ordering = ['-created_at', '-id']
