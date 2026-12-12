from django.core.exceptions import ValidationError as DjangoValidationError
from django.core.validators import validate_email
from django.db import transaction
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission
from apps.alerts.engine import refresh_alerts
from apps.common.errors import KovoError
from apps.common.models import record_deletion
from apps.common.parsing import to_text
from apps.common.views import KovoView
from .models import Supplier


def supplier_json(supplier):
    return {
        'id': supplier.id,
        'name': supplier.name,
        'phone': supplier.phone,
        'contact': supplier.contact,
        'email': supplier.email,
        'is_active': supplier.is_active,
        'created_at': supplier.created_at.isoformat(),
        'updated_at': supplier.updated_at.isoformat(),
    }


def apply_supplier(supplier, data, creating):
    if creating or 'name' in data:
        name = to_text(data.get('name'), 'name', 100)
        if Supplier.objects.filter(name__iexact=name).exclude(pk=supplier.pk).exists():
            raise KovoError('name_taken', 'A supplier already has this name', field='name')
        supplier.name = name
    for field, length in (('phone', 30), ('contact', 100)):
        if field in data:
            setattr(supplier, field, to_text(data[field], field, length, required=False))
    if 'email' in data:
        email = to_text(data['email'], 'email', 150, required=False).lower()
        if email:
            try:
                validate_email(email)
            except DjangoValidationError:
                raise KovoError('field_invalid', 'email is not a valid address', field='email')
        supplier.email = email
    if 'is_active' in data:
        if not isinstance(data['is_active'], bool):
            raise KovoError('field_invalid', 'is_active must be true or false', field='is_active')
        supplier.is_active = data['is_active']


class SupplierListCreateView(KovoView):
    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), HasAnyAppPermission('validate_deliveries')]
        return [IsAuthenticated(), HasAnyAppPermission('validate_deliveries', 'view_prices')]

    def get(self, request):
        return Response([supplier_json(s) for s in Supplier.objects.order_by('name', 'id')])

    def post(self, request):
        supplier = Supplier()
        apply_supplier(supplier, request.data, creating=True)
        supplier.save()
        return Response(supplier_json(supplier), status=status.HTTP_201_CREATED)


class SupplierDetailView(KovoView):
    def get_permissions(self):
        return [IsAuthenticated(), HasAnyAppPermission('validate_deliveries')]

    def _get(self, pk):
        supplier = Supplier.objects.filter(pk=pk).first()
        if supplier is None:
            raise KovoError('not_found', 'Supplier does not exist', status=404)
        return supplier

    def patch(self, request, pk):
        with transaction.atomic():
            supplier = self._get(pk)
            was_active = supplier.is_active
            apply_supplier(supplier, request.data, creating=False)
            supplier.save()
            if supplier.is_active != was_active:
                # Only active suppliers count for the price suggestions.
                refresh_alerts(list(supplier.batches.values_list('article_id', flat=True).distinct()))
        return Response(supplier_json(supplier))

    def delete(self, request, pk):
        supplier = self._get(pk)
        if supplier.batches.exists() or supplier.deliveries.exists():
            raise KovoError('supplier_has_history', 'This supplier has deliveries: turn it off instead')
        with transaction.atomic():
            supplier.delete()
            record_deletion('supplier', pk)
        return Response(status=status.HTTP_204_NO_CONTENT)
