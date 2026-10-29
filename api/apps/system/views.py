import logging

from django.db import transaction
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated

from apps.permissions import IsAdmin
from apps.accounts.models import User, UserRole
from apps.articles.models import Article
from apps.batches.models import Batch
from apps.movements.models import Movement
from apps.alerts.models import Alert
from apps.categories.models import Category
from apps.suppliers.models import Supplier
from apps.deliveries.models import Delivery

from .models import Branding
from .restore import DataRestore, stock_is_empty
from .serializers import BrandingSerializer

logger = logging.getLogger(__name__)


# GET is public so the login screen (pre-auth) can show the restaurant name.
# PATCH is admin-only (set a custom name, or restore the default).
class BrandingView(APIView):
    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAuthenticated(), IsAdmin()]

    def get(self, request):
        return Response(BrandingSerializer(Branding.get_solo()).data)

    def patch(self, request):
        branding = Branding.get_solo()
        # restore=true clears the override -> effective_name falls back to the
        # default in settings.DEFAULT_RESTAURANT_NAME.
        if request.data.get('restore'):
            branding.restaurant_name = ''
        else:
            name = request.data.get('name')
            if name is None:
                return Response({'detail': 'name is required'}, status=status.HTTP_400_BAD_REQUEST)
            branding.restaurant_name = str(name).strip()[:120]
        branding.save()
        return Response(BrandingSerializer(branding).data)


# WHY: a "start fresh" action for reuse / handover. Deletes all operational data
# and every non-admin account, but keeps admin accounts (so nobody is locked
# out) and the branding row. Admin-only and run in a single transaction.
class WipeDatabaseView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    @transaction.atomic
    def post(self, request):
        Movement.objects.all().delete()
        Alert.objects.all().delete()
        Delivery.objects.all().delete()
        Batch.objects.all().delete()
        Article.objects.all().delete()
        Supplier.objects.all().delete()
        Category.objects.all().delete()
        removed, _ = User.objects.exclude(role=UserRole.ADMIN).delete()
        admins_kept = User.objects.filter(role=UserRole.ADMIN).count()
        return Response({
            'detail': 'Database wiped. Admin accounts kept.',
            'removed_users': removed,
            'admins_kept': admins_kept,
        })


# WHY: brings back a data export (categories, suppliers, articles, batches,
# movements, deliveries, alerts, restaurant name). Only on an EMPTY stock, so
# nothing is mixed or duplicated: RESET first, then restore the accounts (so
# history links back to people), then the data. Same protection as the
# accounts export/restore (admin + current password + 'export' throttle).
# `dry_run` checks the whole file and answers what would be restored, which
# people have no account here, and what would be skipped, without writing.
# WHEN: added with the data restore.
class DataRestoreView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'export'

    def post(self, request):
        password = request.data.get('password')
        if not password or not request.user.check_password(password):
            logger.warning('Data restore refused for %s: wrong password', request.user.email)
            return Response({'detail': 'Incorrect password'}, status=status.HTTP_403_FORBIDDEN)

        backup = request.data.get('file')
        if (not isinstance(backup, dict) or backup.get('format') != 'economat-data'
                or backup.get('version') != 1 or not isinstance(backup.get('data'), dict)):
            return Response({'detail': 'Not a data export file'}, status=status.HTTP_400_BAD_REQUEST)
        if not stock_is_empty():
            return Response({'detail': 'Stock is not empty'}, status=status.HTTP_409_CONFLICT)

        dry_run = request.data.get('dry_run') is True
        restore = DataRestore(backup)
        restore.plan()
        if not dry_run:
            restore.apply()
            logger.info('Data restored by %s: %s', request.user.email, restore.summary()['counts'])
        return Response({'dry_run': dry_run, **restore.summary()})