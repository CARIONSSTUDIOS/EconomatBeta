from django.db import models


class StorageLocation(models.Model):
    """A fridge, a freezer, a dry store... Its QR label, stuck on the door,
    lists what's inside, earliest expiry first. The location is set once per
    product, and every lot of that product is there."""

    name = models.CharField(max_length=60)
    # Short code printed in the QR, e.g. ZN-FRIGO1. Stored in capitals.
    code = models.CharField(max_length=40, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)

    class Meta:
        db_table = 'storage_locations'
        ordering = ['name', 'id']

    def __str__(self):
        return self.name
