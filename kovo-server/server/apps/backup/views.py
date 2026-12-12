from django.conf import settings
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle

from apps.accounts.permissions import IsAdmin
from apps.accounts.reauth import confirm_password
from apps.common.errors import KovoError
from apps.common.views import KovoView
from apps.system.audit import audit
from .exporting import accounts_file, data_file
from .fileformat import ACCOUNTS, DATA, check_file
from .restoring import DataRestore, restore_accounts, stock_is_empty


class SensitiveView(KovoView):
    """Exports and restores: admins only, with the admin's password typed
    again (accounts/reauth.py)."""

    permission_classes = [IsAuthenticated, IsAdmin]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = 'sensitive'

    def check_password(self, request, action):
        confirm_password(request, action)


class AccountsExportView(SensitiveView):
    def post(self, request):
        self.check_password(request, 'Accounts export')
        file = accounts_file()
        audit(request.user, 'backup.accounts_exported', count=file['header']['counts']['accounts'])
        return Response(file)


class DataExportView(SensitiveView):
    def post(self, request):
        self.check_password(request, 'Data export')
        file = data_file()
        audit(request.user, 'backup.data_exported', counts=file['header']['counts'])
        return Response(file)


class AccountsRestoreView(SensitiveView):
    def post(self, request):
        self.check_password(request, 'Accounts restore')
        file = request.data.get('file')
        header = check_file(file, ACCOUNTS, 'accounts', request.data.get('confirm_restaurant_name'))
        dry_run = request.data.get('dry_run') is True
        result = restore_accounts(file, dry_run)
        if not dry_run:
            audit(request.user, 'backup.accounts_restored', created=result['created'], kept=result['kept'],
                  from_restaurant=header['restaurant_id'], file_date=header['created_at'])
        return Response(result)


class DataRestoreView(SensitiveView):
    def post(self, request):
        self.check_password(request, 'Data restore')
        file = request.data.get('file')
        header = check_file(file, DATA, 'data', request.data.get('confirm_restaurant_name'))
        if not stock_is_empty():
            raise KovoError('stock_not_empty', 'Restore only works on an empty stock: reset first', status=409)
        dry_run = request.data.get('dry_run') is True
        restore = DataRestore(file).plan()
        if not dry_run:
            restore.apply(same_restaurant=header['restaurant_id'] == settings.KOVO_RESTAURANT_ID)
            audit(request.user, 'backup.data_restored', counts=restore.summary()['counts'],
                  from_restaurant=header['restaurant_id'], file_date=header['created_at'])
        return Response({'dry_run': dry_run, **restore.summary()})
