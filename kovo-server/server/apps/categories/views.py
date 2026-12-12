from django.db import transaction
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission
from apps.alerts.engine import refresh_alerts
from apps.common.errors import KovoError
from apps.common.models import record_deletion
from apps.common.parsing import to_int, to_text
from apps.common.views import KovoView
from .models import Category, CategoryMode


def category_json(category):
    return {
        'id': category.id,
        'name': category.name,
        'mode': category.mode,
        'default_threshold': category.default_threshold,
        'critical_threshold': category.critical_threshold,
        'soon_expires_days': category.soon_expires_days,
        'auto_expiration_days': category.auto_expiration_days,
        'updated_at': category.updated_at.isoformat(),
    }


def apply_category(category, data, creating):
    if creating or 'name' in data:
        name = to_text(data.get('name'), 'name', 50)
        if Category.objects.filter(name__iexact=name).exclude(pk=category.pk).exists():
            raise KovoError('name_taken', 'A category already has this name', field='name')
        category.name = name
    if 'mode' in data:
        if data['mode'] not in CategoryMode.values:
            raise KovoError('field_invalid', 'mode must be standard or fefo', field='mode')
        category.mode = data['mode']
    for field, maximum in (('default_threshold', 1_000_000), ('critical_threshold', 1_000_000),
                           ('soon_expires_days', 365)):
        if field in data:
            setattr(category, field, to_int(data[field], field, minimum=0, maximum=maximum))
    if 'auto_expiration_days' in data:
        category.auto_expiration_days = to_int(data['auto_expiration_days'], 'auto_expiration_days',
                                               minimum=1, maximum=3650, required=False)


class CategoryListCreateView(KovoView):
    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), HasAnyAppPermission('manage_categories', 'edit_thresholds')]
        return [IsAuthenticated()]

    def get(self, request):
        return Response([category_json(c) for c in Category.objects.order_by('name', 'id')])

    def post(self, request):
        category = Category()
        apply_category(category, request.data, creating=True)
        category.save()
        return Response(category_json(category), status=status.HTTP_201_CREATED)


class CategoryDetailView(KovoView):
    def get_permissions(self):
        if self.request.method == 'DELETE':
            return [IsAuthenticated(), HasAnyAppPermission('manage_categories')]
        return [IsAuthenticated(), HasAnyAppPermission('manage_categories', 'edit_thresholds')]

    def _get(self, pk):
        category = Category.objects.filter(pk=pk).first()
        if category is None:
            raise KovoError('not_found', 'Category does not exist', status=404)
        return category

    def patch(self, request, pk):
        with transaction.atomic():
            category = self._get(pk)
            apply_category(category, request.data, creating=False)
            category.save()
            # Its thresholds and windows decide its products' statuses.
            refresh_alerts(list(category.articles.values_list('id', flat=True)))
        return Response(category_json(category))

    def delete(self, request, pk):
        category = self._get(pk)
        if category.articles.exists():
            raise KovoError('category_not_empty', 'The category still has products')
        with transaction.atomic():
            category.delete()
            record_deletion('category', pk)
        return Response(status=status.HTTP_204_NO_CONTENT)
