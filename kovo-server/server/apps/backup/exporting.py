"""Backups are made by the server, in one transaction, so every table comes
from the same moment (today the app assembles the data file from its own
lists: web_merge_plan problem D)."""
from contextlib import contextmanager

from django.db import connection, transaction

from apps.accounts.models import User, UserPhoto, UserStatus
from apps.accounts.photos import to_data_url
from apps.articles.models import Article
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.deliveries.models import Delivery
from apps.locations.models import StorageLocation
from apps.movements.models import Movement
from apps.suppliers.models import Supplier
from apps.system.models import AuditEntry, RestaurantSettings
from .fileformat import ACCOUNTS, DATA, make_file


def _iso(value):
    return value.isoformat() if value is not None else None


@contextmanager
def snapshot():
    """One transaction in which every read sees the same moment. On
    PostgreSQL that takes REPEATABLE READ, which can only be asked as a
    transaction's first statement: so not when already inside one (tests)."""
    outermost = not connection.in_atomic_block
    with transaction.atomic():
        if outermost and connection.vendor == 'postgresql':
            with connection.cursor() as cursor:
                cursor.execute('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ')
        yield


def accounts_file():
    with snapshot():
        photos = {p.user_id: to_data_url(p.content_type, p.data) for p in UserPhoto.objects.all()}
        accounts = [{
            'id': u.id, 'name': u.name, 'email': u.email, 'role': u.role, 'status': u.status,
            'permissions': u.permissions, 'created_at': _iso(u.created_at), 'photo': photos.get(u.id),
        } for u in User.objects.exclude(status=UserStatus.DELETED).order_by('id')]
    return make_file(ACCOUNTS, 'accounts', accounts, {'accounts': len(accounts)})


def data_file():
    with snapshot():
        s = RestaurantSettings.load()
        data = {
            'settings': {
                'name': s.name,
                'currency': {'code': s.currency_code, 'symbol': s.currency_symbol,
                             'decimals': s.currency_decimals, 'position': s.currency_position},
                'time_zone': s.time_zone, 'language': s.language, 'label_format': s.effective_label_format,
                'lot_code_prefix': s.lot_code_prefix, 'history_retention_days': s.history_retention_days,
            },
            'locations': [{'id': x.id, 'name': x.name, 'code': x.code, 'created_at': _iso(x.created_at)}
                          for x in StorageLocation.objects.order_by('id')],
            'categories': [{
                'id': x.id, 'name': x.name, 'mode': x.mode, 'default_threshold': x.default_threshold,
                'critical_threshold': x.critical_threshold, 'soon_expires_days': x.soon_expires_days,
                'auto_expiration_days': x.auto_expiration_days, 'created_at': _iso(x.created_at),
            } for x in Category.objects.order_by('id')],
            'suppliers': [{
                'id': x.id, 'name': x.name, 'phone': x.phone, 'contact': x.contact, 'email': x.email,
                'is_active': x.is_active, 'created_at': _iso(x.created_at),
            } for x in Supplier.objects.order_by('id')],
            'articles': [{
                'id': x.id, 'name': x.name, 'category': x.category_id, 'unit': x.unit,
                'min_threshold': x.min_threshold, 'storage_location': x.storage_location_id,
                'created_at': _iso(x.created_at),
            } for x in Article.objects.order_by('id')],
            'deliveries': [{
                'id': x.id, 'reference': x.reference, 'supplier': x.supplier_id, 'delivered_at': _iso(x.delivered_at),
                'note': x.note, 'validated_by': x.validated_by_id, 'validated_by_name': x.validated_by_name,
                'created_at': _iso(x.created_at),
            } for x in Delivery.objects.order_by('id')],
            'lots': [{
                'id': x.id, 'article': x.article_id, 'supplier': x.supplier_id, 'delivery': x.delivery_id,
                'code': x.code, 'quantity': x.quantity, 'initial_quantity': x.initial_quantity,
                'purchase_price': str(x.purchase_price), 'expiry_date': _iso(x.expiry_date),
                'received_at': _iso(x.received_at), 'created_at': _iso(x.created_at), 'deleted_at': _iso(x.deleted_at),
            } for x in Batch.objects.order_by('id')],
            'movements': [{
                'id': x.id, 'type': x.type, 'article': x.article_id, 'lot': x.batch_id, 'quantity': x.quantity,
                'lot_quantity_before': x.lot_quantity_before, 'lot_quantity_after': x.lot_quantity_after,
                'note': x.note, 'details': x.details, 'user': x.user_id, 'user_name': x.user_name,
                'created_at': _iso(x.created_at),
            } for x in Movement.objects.order_by('id')],
            'audit': [{
                'at': _iso(x.at), 'actor_id': x.actor_id, 'actor_name': x.actor_name, 'action': x.action,
                'target_type': x.target_type, 'target_id': x.target_id, 'target_label': x.target_label,
                'details': x.details,
            } for x in AuditEntry.objects.order_by('id')],
        }
    counts = {key: len(rows) for key, rows in data.items() if isinstance(rows, list)}
    return make_file(DATA, 'data', data, counts)
