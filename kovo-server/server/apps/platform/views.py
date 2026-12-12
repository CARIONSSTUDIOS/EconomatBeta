"""The console's routes on this restaurant server (/api/platform/).

What the console may do here is small on purpose: read the server's health
and counts (never anyone's data), create the owner's account with no
password, confirm or refuse the password the owner chose (plan §2.6), and
list or revoke devices. Each change goes to the restaurant's audit log,
where its admins see it.
"""
from django.conf import settings
from django.db import connection, transaction
from django.db.migrations.executor import MigrationExecutor
from django.utils import timezone
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

from apps.accounts.models import User, UserRole, UserStatus
from apps.common.errors import KovoError
from apps.common.parsing import to_text
from apps.common.views import KovoView
from apps.devices.models import Device
from apps.devices.views import device_row, revoke, signed_in_by_device
from apps.system.audit import audit
from apps.system.models import RestaurantSettings
from .auth import check_request


class PlatformView(KovoView):
    permission_classes = [AllowAny]
    authentication_classes = []
    terms_exempt = True

    def initial(self, request, *args, **kwargs):
        check_request(request._request)
        super().initial(request, *args, **kwargs)

    def operator(self, request):
        return 'Console: ' + to_text(request.data.get('operator'), 'operator', 80)


def _owner_row(user):
    return {'id': user.id, 'name': user.name, 'email': user.email, 'role': user.role, 'status': user.status,
            'password_chosen_at': user.password_set_at.isoformat() if user.password_set_at else None}


def _find_owner(request):
    email = to_text(request.data.get('email'), 'email', 150).lower()
    return email, User.objects.filter(email__iexact=email).exclude(status=UserStatus.DELETED).first()


class StatusView(PlatformView):
    """Technical health only: versions, migrations, counts."""

    def get(self, request):
        executor = MigrationExecutor(connection)
        pending = bool(executor.migration_plan(executor.loader.graph.leaf_nodes()))
        accounts = User.objects.exclude(status=UserStatus.DELETED)
        return Response({
            'restaurant': {'id': settings.KOVO_RESTAURANT_ID, 'slug': settings.KOVO_RESTAURANT_SLUG,
                           'name': RestaurantSettings.load().name},
            'server_version': settings.KOVO_VERSION,
            'terms_version': settings.KOVO_TERMS_VERSION,
            'min_app_version': settings.KOVO_MIN_APP_VERSION,
            'migrations_pending': pending,
            'accounts': {
                'active': accounts.filter(status=UserStatus.ACTIVE).count(),
                'admins_active': accounts.filter(status=UserStatus.ACTIVE, role=UserRole.ADMIN).count(),
                'waiting': accounts.filter(status__in=[UserStatus.PENDING, UserStatus.RESTORED]).count(),
            },
            'devices': {'enrolled': Device.objects.filter(revoked_at=None).count()},
            'support_access_open': RestaurantSettings.load().support_access_open,
            'time': timezone.now().isoformat(),
        })


class OwnerView(PlatformView):
    """Creates the owner's admin account, with no password: the owner
    chooses one at the sign-in screen. An existing account is left as it is."""

    def post(self, request):
        operator = self.operator(request)
        email, user = _find_owner(request)
        created = False
        if user is None:
            name = to_text(request.data.get('name'), 'name', 100)
            with transaction.atomic():
                user = User.objects.create_user(email=email, name=name, role=UserRole.ADMIN,
                                                status=UserStatus.TO_RESTORE)
                audit(operator, 'owner.created', user)
            created = True
        return Response({'owner': _owner_row(user), 'created': created}, status=201 if created else 200)


class OwnerStateView(PlatformView):
    def post(self, request):
        _, user = _find_owner(request)
        if user is None:
            raise KovoError('owner_not_found', 'No account with this e-mail', status=404)
        return Response({'owner': _owner_row(user)})


class OwnerConfirmView(PlatformView):
    """The restaurant has no admin yet, so the console's operator confirms
    the owner's chosen password, after checking with them that it was them."""

    def post(self, request):
        operator = self.operator(request)
        _, user = _find_owner(request)
        if user is None:
            raise KovoError('owner_not_found', 'No account with this e-mail', status=404)
        if user.status == UserStatus.ACTIVE and user.role == UserRole.ADMIN:
            return Response({'owner': _owner_row(user)})
        if user.role != UserRole.ADMIN:
            raise KovoError('owner_not_admin', 'This account is not an administrator', status=409)
        if user.status != UserStatus.RESTORED or not user.has_usable_password():
            raise KovoError('owner_not_ready', 'The owner has not chosen a password yet', status=409,
                            account_status=user.status)
        with transaction.atomic():
            user.status = UserStatus.ACTIVE
            user.save(update_fields=['status'])
            audit(operator, 'owner.confirmed', user)
        return Response({'owner': _owner_row(user)})


class OwnerRefuseView(PlatformView):
    """The owner says they didn't choose that password: it's removed, and
    they choose one again."""

    def post(self, request):
        operator = self.operator(request)
        _, user = _find_owner(request)
        if user is None:
            raise KovoError('owner_not_found', 'No account with this e-mail', status=404)
        if user.status != UserStatus.RESTORED:
            raise KovoError('owner_not_ready', 'No chosen password to refuse', status=409,
                            account_status=user.status)
        with transaction.atomic():
            user.status = UserStatus.TO_RESTORE
            user.set_unusable_password()
            user.password_set_at = None
            user.save(update_fields=['status', 'password', 'password_set_at'])
            audit(operator, 'owner.refused', user)
        return Response({'owner': _owner_row(user)})


class DevicesView(PlatformView):
    def get(self, request):
        signed_in = signed_in_by_device()
        return Response([{**device_row(d, signed_in), 'activation_id': d.activation_id}
                         for d in Device.objects.all()])


class DeviceRevokeView(PlatformView):
    def post(self, request):
        operator = self.operator(request)
        activation_id = to_text(request.data.get('activation_id'), 'activation_id', 24)
        device = Device.objects.filter(activation_id=activation_id).first()
        if device is None:
            raise KovoError('device_not_found', 'No device enrolled with this activation', status=404)
        was_active = device.revoked_at is None
        with transaction.atomic():
            revoke(device, operator)
            if was_active:
                audit(operator, 'device.revoked', device)
        return Response({**device_row(device, signed_in_by_device()), 'activation_id': device.activation_id})
