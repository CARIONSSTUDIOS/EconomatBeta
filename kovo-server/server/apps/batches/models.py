from django.db import models


class Batch(models.Model):
    """A lot: portions of one product received together, with one expiry date.

    A lot is in service as soon as it's delivered. Its status (in service,
    nearly used up, expired, used up) is computed by rules.py, never stored.
    A deleted lot keeps its row, so the history still shows which lot it was
    and its printed label says "deleted" when scanned.
    """

    article = models.ForeignKey('articles.Article', on_delete=models.PROTECT, related_name='batches')
    supplier = models.ForeignKey('suppliers.Supplier', on_delete=models.PROTECT, null=True, blank=True,
                                 related_name='batches')
    delivery = models.ForeignKey('deliveries.Delivery', on_delete=models.PROTECT, null=True, blank=True,
                                 related_name='lots')
    # Printed on the label and in its QR code. Never reused.
    code = models.CharField(max_length=40, unique=True)
    quantity = models.PositiveIntegerField()
    initial_quantity = models.PositiveIntegerField()
    # Price paid per portion, in the restaurant's currency.
    purchase_price = models.DecimalField(max_digits=14, decimal_places=3, default=0)
    # Empty for products that don't expire (never in a FEFO category).
    expiry_date = models.DateField(null=True, blank=True)
    received_at = models.DateField()
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    deleted_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'batches'
        indexes = [models.Index(fields=['article', 'expiry_date'])]

    def __str__(self):
        return self.code
