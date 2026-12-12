from django.db import models
from django.db.models.functions import Lower


class Supplier(models.Model):
    name = models.CharField(max_length=100)
    phone = models.CharField(max_length=30, blank=True, default='')
    contact = models.CharField(max_length=100, blank=True, default='')
    email = models.EmailField(max_length=150, blank=True, default='')
    # A supplier with history can't be deleted (its prices would lose their
    # source); it's turned off instead.
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)

    class Meta:
        db_table = 'suppliers'
        constraints = [models.UniqueConstraint(Lower('name'), name='supplier_name_unique')]

    def __str__(self):
        return self.name
