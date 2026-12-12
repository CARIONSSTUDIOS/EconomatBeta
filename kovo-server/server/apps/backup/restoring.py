"""Restoring the two backup files.

Accounts first: each account that could sign in comes back without a password
(to_restore); its owner chooses one and an admin confirms. Then the data,
only on an empty stock, all or nothing, with the original ids (safe: each
restaurant has its own database). History links back to people through
`legacy_id`. Both can run as a preview (`dry_run`) that writes nothing.
"""
import base64
import binascii

from django.core.exceptions import ValidationError as DjangoValidationError
from django.core.management.color import no_style
from django.core.validators import validate_email
from django.db import connection, transaction
from django.utils import timezone
from django.utils.dateparse import parse_datetime

from apps.accounts.models import User, UserPhoto, UserRole, UserStatus
from apps.accounts.permissions import ALL_APP_PERMISSIONS
from apps.accounts.photos import clean_image, etag_of
from apps.alerts.engine import refresh_alerts
from apps.alerts.models import Alert
from apps.articles.models import Article
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.common.errors import KovoError
from apps.deliveries.models import Delivery
from apps.locations.models import StorageLocation
from apps.movements.models import Movement
from apps.suppliers.models import Supplier
from apps.system.models import AuditEntry, RestaurantSettings
from apps.system.serializers import apply_changes


# ---- Accounts -------------------------------------------------------------

def _photo(value):
    if not isinstance(value, str) or not value.startswith('data:image/') or ';base64,' not in value:
        return None
    try:
        return clean_image(base64.b64decode(value.split(',', 1)[1], validate=True))
    except (KovoError, binascii.Error, ValueError):
        return None


def _account(entry):
    """One account of the file, checked and cleaned, or None if unusable.
    The file is never trusted for the status: whoever could sign in comes
    back as to_restore; disabled and rejected accounts stay so."""
    if not isinstance(entry, dict):
        return None
    email = str(entry.get('email') or '').strip().lower()
    name = str(entry.get('name') or '').strip()[:100]
    try:
        validate_email(email)
    except DjangoValidationError:
        return None
    if not name or len(email) > 150 or entry.get('role') not in UserRole.values:
        return None
    status = entry.get('status')
    rights = entry.get('permissions')
    old_id = entry.get('id')
    return {
        'email': email, 'name': name, 'role': entry['role'],
        'status': status if status in (UserStatus.DISABLED, UserStatus.REJECTED) else UserStatus.TO_RESTORE,
        'permissions': [p for p in rights if p in ALL_APP_PERMISSIONS] if isinstance(rights, list) else [],
        'legacy_id': old_id if isinstance(old_id, int) and not isinstance(old_id, bool) else None,
        'photo': _photo(entry.get('photo')),
    }


def restore_accounts(file, dry_run):
    existing = {u.email.lower(): u for u in User.objects.exclude(status=UserStatus.DELETED)}
    to_create, kept, invalid, seen = [], [], 0, set()
    rows = file.get('accounts')
    for entry in rows if isinstance(rows, list) else []:
        account = _account(entry)
        if account is None or account['email'] in seen:
            invalid += 1
            continue
        seen.add(account['email'])
        if account['email'] in existing:
            kept.append((existing[account['email']], account['legacy_id']))
        else:
            to_create.append(account)
    if not dry_run:
        with transaction.atomic():
            for account in to_create:
                photo = account.pop('photo')
                user = User(**account)
                user.set_unusable_password()
                if photo:
                    user.photo_etag = etag_of(photo[0])
                user.save()
                if photo:
                    data, content_type, width, height = photo
                    UserPhoto.objects.create(user=user, data=data, content_type=content_type, width=width,
                                             height=height)
            # Kept accounts are the same people: link their old id too.
            for user, legacy_id in kept:
                if legacy_id is not None:
                    user.legacy_id = legacy_id
                    user.save(update_fields=['legacy_id'])
    return {
        'dry_run': dry_run,
        'created': len(to_create),
        'to_restore': sum(1 for a in to_create if a['status'] == UserStatus.TO_RESTORE),
        'kept': len(kept),
        'invalid': invalid,
    }


# ---- Data -----------------------------------------------------------------

# Parents first. For each table: its key in the file, the model, plain fields,
# links (file field -> (table, required, model field)), people links, unique
# values (field, compare without case), dates the database would set to "now".
TABLES = [
    ('locations', StorageLocation, ['name', 'code'], {}, [], [('code', False)], ['created_at']),
    ('categories', Category, ['name', 'mode', 'default_threshold', 'critical_threshold', 'soon_expires_days',
                              'auto_expiration_days'], {}, [], [('name', True)], ['created_at']),
    ('suppliers', Supplier, ['name', 'phone', 'contact', 'email', 'is_active'], {}, [], [('name', True)],
     ['created_at']),
    ('articles', Article, ['name', 'unit', 'min_threshold'],
     {'category': ('categories', True, 'category'), 'storage_location': ('locations', False, 'storage_location')},
     [], [('name', True)], ['created_at']),
    ('deliveries', Delivery, ['reference', 'delivered_at', 'note', 'validated_by_name'],
     {'supplier': ('suppliers', True, 'supplier')}, ['validated_by'], [('reference', False)], ['created_at']),
    ('lots', Batch, ['code', 'quantity', 'initial_quantity', 'purchase_price', 'expiry_date', 'received_at',
                     'deleted_at'],
     {'article': ('articles', True, 'article'), 'supplier': ('suppliers', False, 'supplier'),
      'delivery': ('deliveries', False, 'delivery')}, [], [('code', False)], ['created_at']),
    ('movements', Movement, ['type', 'quantity', 'lot_quantity_before', 'lot_quantity_after', 'note', 'details',
                             'user_name'],
     {'article': ('articles', True, 'article'), 'lot': ('lots', True, 'batch')}, ['user'], [], ['created_at']),
]

STOCK_MODELS = [StorageLocation, Category, Supplier, Article, Delivery, Batch, Movement, Alert]


def stock_is_empty():
    return not any(model.objects.exists() for model in STOCK_MODELS)


def _aware(value):
    moment = parse_datetime(value) if isinstance(value, str) else None
    if moment is not None and timezone.is_naive(moment):
        moment = timezone.make_aware(moment)
    return moment


class DataRestore:
    """Reads and checks the whole file first (plan); writes only in apply()."""

    def __init__(self, file):
        self.data = file.get('data') if isinstance(file.get('data'), dict) else {}
        self.created_at = _aware(file['header'].get('created_at')) or timezone.now()
        self.objects = {}   # table -> [(instance, {date field: value})]
        self.skipped = {}   # table -> count
        self.people = {}    # old user id -> User or None
        self.names = {}     # old user id -> a name seen in the file
        self.lot_article = {}

    def _person(self, old_id):
        """The account that is this person here, or None.
        1. Linked by the accounts restore (legacy_id = id in the file).
        2. Same id, never restored, and it already existed when the backup was
           made: same server, same person (e.g. an admin kept by the reset)."""
        if not isinstance(old_id, int) or isinstance(old_id, bool):
            return None
        if old_id not in self.people:
            user = User.objects.filter(legacy_id=old_id).order_by('-id').first()
            if user is None:
                user = User.objects.filter(pk=old_id, legacy_id__isnull=True,
                                           created_at__lte=self.created_at).first()
            self.people[old_id] = user
        return self.people[old_id]

    def plan(self):
        kept = {}
        for table, model, fields, links, people, uniques, dates in TABLES:
            rows = self.data.get(table)
            kept[table] = set()
            seen = {field: set() for field, _ in uniques}
            self.objects[table] = []
            skipped = 0
            for row in rows if isinstance(rows, list) else []:
                obj = self._build(row, model, fields, links, people, kept, uniques, seen)
                if obj is None:
                    skipped += 1
                    continue
                kept[table].add(obj.pk)
                if model is Batch:
                    self.lot_article[obj.pk] = obj.article_id
                self.objects[table].append((obj, {d: _aware(row.get(d)) for d in dates}))
            if skipped:
                self.skipped[table] = skipped
        return self

    def _build(self, row, model, fields, links, people, kept, uniques, seen):
        if not isinstance(row, dict):
            return None
        pk = row.get('id')
        if not isinstance(pk, int) or isinstance(pk, bool) or pk < 1:
            return None
        obj = model(pk=pk)
        for field in fields:
            if field in row:
                setattr(obj, field, row[field])
        for file_field, (parent, required, model_field) in links.items():
            parent_id = row.get(file_field)
            if parent_id in kept[parent]:
                setattr(obj, f'{model_field}_id', parent_id)
            elif required:
                return None  # its parent isn't in the file, or was skipped
        for field in people:
            old_id = row.get(field)
            person = self._person(old_id)
            setattr(obj, field, person)
            if person is None and isinstance(old_id, int):
                name = row.get('user_name') or row.get('validated_by_name') or ''
                self.names[old_id] = self.names.get(old_id) or str(name)
        # A movement's lot must be one of its product's lots.
        if model is Movement and self.lot_article.get(obj.batch_id) != obj.article_id:
            return None
        try:
            obj.full_clean(exclude=[spec[2] for spec in links.values()] + people,
                           validate_unique=False, validate_constraints=False)
        except DjangoValidationError:
            return None
        for field, ignore_case in uniques:
            value = getattr(obj, field)
            value = value.lower() if ignore_case and isinstance(value, str) else value
            if value in seen[field]:
                return None
            seen[field].add(value)
        return obj

    def summary(self):
        missing = [old_id for old_id, user in self.people.items() if user is None]
        names = sorted({self.names[i] for i in missing if self.names.get(i)})
        return {
            'counts': {table: len(objects) for table, objects in self.objects.items()},
            'skipped': self.skipped,
            # People the file names who have no account here: the app suggests
            # restoring the accounts first.
            'missing_people': {'count': len(missing), 'names': names[:5]},
        }

    @transaction.atomic
    def apply(self, same_restaurant):
        models = []
        for table, model, *_rest, dates in TABLES:
            pairs = self.objects[table]
            if not pairs:
                continue
            models.append(model)
            instances = [obj for obj, _ in pairs]
            model.objects.bulk_create(instances, batch_size=500)
            # bulk_create stamped "now" on these dates: put the real ones back.
            for obj, values in pairs:
                for field, value in values.items():
                    if value is not None:
                        setattr(obj, field, value)
            model.objects.bulk_update(instances, dates, batch_size=500)
        # The next ids start after the restored ones (PostgreSQL sequences).
        with connection.cursor() as cursor:
            for sql in connection.ops.sequence_reset_sql(no_style(), models):
                cursor.execute(sql)
        self._restore_settings(same_restaurant)
        self._restore_audit()
        obj = RestaurantSettings.locked()
        obj.data_replaced_at = timezone.now()
        obj.save()
        refresh_alerts()

    def _restore_settings(self, same_restaurant):
        wanted = self.data.get('settings')
        if not isinstance(wanted, dict):
            return
        if not same_restaurant:
            wanted = {k: v for k, v in wanted.items() if k != 'name'}
        obj = RestaurantSettings.locked()
        try:
            if apply_changes(obj, wanted):
                obj.save()
        except KovoError:
            self.skipped['settings'] = 1

    def _restore_audit(self):
        rows = self.data.get('audit')
        entries = []
        for row in rows if isinstance(rows, list) else []:
            if not isinstance(row, dict) or not isinstance(row.get('action'), str) or not _aware(row.get('at')):
                continue
            actor = self._person(row.get('actor_id'))
            details = row.get('details') if isinstance(row.get('details'), dict) else {}
            entries.append(AuditEntry(
                at=_aware(row['at']),
                actor_id=actor.pk if actor else None,
                actor_name=str(row.get('actor_name') or '')[:100], action=row['action'][:60],
                target_type=str(row.get('target_type') or '')[:30], target_id=str(row.get('target_id') or '')[:40],
                target_label=str(row.get('target_label') or '')[:150],
                details={**details, 'restored_from_backup': True},
            ))
        AuditEntry.objects.bulk_create(entries, batch_size=500)
