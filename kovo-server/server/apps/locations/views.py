from django.conf import settings
from django.db import transaction
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from apps.accounts.permissions import HasAnyAppPermission
from apps.batches import rules
from apps.batches.models import Batch
from apps.common.errors import KovoError
from apps.common.models import record_deletion
from apps.common.parsing import random_code, to_code, to_text
from apps.common.views import KovoView
from apps.system.clock import local_today
from .models import StorageLocation


def location_json(location):
    return {
        'id': location.id,
        'name': location.name,
        'code': location.code,
        'qr': f'kovo://{settings.KOVO_RESTAURANT_SLUG}/zone/{location.code}',
        'updated_at': location.updated_at.isoformat(),
    }


def location_contents(location, today):
    """What the location holds, in the order it should be used: the lot that
    expires first on top. Empty lots aren't listed."""
    lots = (Batch.objects.filter(article__storage_location=location, deleted_at__isnull=True, quantity__gt=0)
            .select_related('article'))
    rows = sorted(lots, key=lambda lot: (lot.expiry_date is None, lot.expiry_date, lot.article.name.lower(), lot.id))
    return [{
        'lot': {'id': lot.id, 'code': lot.code, 'quantity': lot.quantity,
                'expiry_date': lot.expiry_date.isoformat() if lot.expiry_date else None},
        'product': {'id': lot.article_id, 'name': lot.article.name, 'unit': lot.article.unit},
        'expired': rules.is_expired(lot.expiry_date, today),
        'days_left': rules.days_left(lot.expiry_date, today),
    } for lot in rows]


def _unique_code(code, exclude_pk=None):
    if StorageLocation.objects.filter(code=code).exclude(pk=exclude_pk).exists():
        raise KovoError('code_taken', f'A location already has the code {code}', field='code')
    return code


class LocationListCreateView(KovoView):
    """Every signed-in person reads the locations (a cook scans a fridge);
    creating them is part of the catalogue, like categories."""

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), HasAnyAppPermission('manage_categories')]
        return [IsAuthenticated()]

    def get(self, request):
        return Response([location_json(loc) for loc in StorageLocation.objects.all()])

    def post(self, request):
        name = to_text(request.data.get('name'), 'name', 60)
        code = to_code(request.data.get('code'), 'code', required=False)
        if not code:
            code = f'ZN-{random_code(4)}'
            while StorageLocation.objects.filter(code=code).exists():
                code = f'ZN-{random_code(4)}'
        location = StorageLocation.objects.create(name=name, code=_unique_code(code))
        return Response(location_json(location), status=status.HTTP_201_CREATED)


class LocationDetailView(KovoView):
    def get_permissions(self):
        return [IsAuthenticated(), HasAnyAppPermission('manage_categories')]

    def _get(self, pk):
        location = StorageLocation.objects.filter(pk=pk).first()
        if location is None:
            raise KovoError('not_found', 'Location does not exist', status=404)
        return location

    def patch(self, request, pk):
        location = self._get(pk)
        if 'name' in request.data:
            location.name = to_text(request.data['name'], 'name', 60)
        if 'code' in request.data:
            location.code = _unique_code(to_code(request.data['code'], 'code'), exclude_pk=location.pk)
        location.save()
        return Response(location_json(location))

    def delete(self, request, pk):
        location = self._get(pk)
        with transaction.atomic():
            location.delete()  # its products stay, without a location
            record_deletion('location', pk)
        return Response(status=status.HTTP_204_NO_CONTENT)


class LocationContentsView(KovoView):
    def get(self, request, pk):
        location = StorageLocation.objects.filter(pk=pk).first()
        if location is None:
            raise KovoError('not_found', 'Location does not exist', status=404)
        return Response({'location': location_json(location), 'contents': location_contents(location, local_today())})
