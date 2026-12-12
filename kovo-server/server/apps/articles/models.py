from django.db import models
from django.db.models.functions import Lower


class Article(models.Model):
    """A product. Its stock is the sum of its open lots: never stored, so it
    can't drift from them."""

    name = models.CharField(max_length=100)
    category = models.ForeignKey('categories.Category', on_delete=models.PROTECT, related_name='articles')
    # Lots are counted in portions.
    unit = models.CharField(max_length=20, default='portion')
    # At or under this quantity, the product is "low stock".
    min_threshold = models.PositiveIntegerField(default=0)
    # Deleting a location leaves its products without one.
    storage_location = models.ForeignKey('locations.StorageLocation', on_delete=models.SET_NULL,
                                         null=True, blank=True, related_name='articles')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)

    class Meta:
        db_table = 'articles'
        constraints = [models.UniqueConstraint(Lower('name'), name='article_name_unique')]

    def __str__(self):
        return self.name
