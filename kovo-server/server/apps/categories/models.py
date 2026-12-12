from django.db import models
from django.db.models.functions import Lower


class CategoryMode(models.TextChoices):
    STANDARD = 'standard', 'Standard'
    # Kitchen exits must take the lot that expires first.
    FEFO = 'fefo', 'FEFO strict'


class Category(models.Model):
    """A family of products, and the stock rules its products share."""

    name = models.CharField(max_length=50)
    mode = models.CharField(max_length=20, choices=CategoryMode.choices, default=CategoryMode.STANDARD)
    # Low-stock threshold proposed for a new product of this category.
    default_threshold = models.PositiveIntegerField(default=0)
    # At or under this quantity, a product is "critical".
    critical_threshold = models.PositiveIntegerField(default=0)
    # A lot "expires soon" from this many days before its date.
    soon_expires_days = models.PositiveIntegerField(default=0)
    # Expiry suggested at delivery: delivery date + this many days.
    auto_expiration_days = models.PositiveIntegerField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)

    class Meta:
        db_table = 'categories'
        constraints = [models.UniqueConstraint(Lower('name'), name='category_name_unique')]

    def __str__(self):
        return self.name
