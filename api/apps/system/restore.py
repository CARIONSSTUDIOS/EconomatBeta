"""Data restore: puts an `economat-data` export back on an empty stock.

WHY: the app could export the data but nothing could bring it back. The rows
keep their original ids, so every link inside the file stays right (batches ->
articles, movements -> batches, delivery lines...), then the id sequences are
moved past them. People are linked through the accounts restore (`legacy_id`):
restore the accounts first, or movements keep only their author's name.
WHEN: added with the data restore (after the accounts restore).
"""
from django.core.exceptions import ValidationError
from django.core.management.color import no_style
from django.db import connection, transaction
from django.utils import timezone
from django.utils.dateparse import parse_date, parse_datetime

from apps.accounts.models import User
from apps.alerts.models import Alert
from apps.articles.models import Article
from apps.batches.models import Batch
from apps.categories.models import Category
from apps.deliveries.models import Delivery
from apps.movements.models import Movement
from apps.suppliers.models import Supplier

from .models import Branding

# Parents first. For each table: model, plain fields, links to other tables
# (field -> (table, required)), people links, unique field, dates the database
# would otherwise set to "now" (auto_now_add).
TABLES = [
    ('categories', Category, ['name', 'mode', 'default_threshold', 'critical_threshold', 'soon_expires_days',
                              'auto_expiration_days', 'switch_threshold'], {}, [], 'name', []),
    ('suppliers', Supplier, ['name', 'phone', 'contact', 'email', 'is_active'], {}, [], 'name', ['created_at']),
    ('articles', Article, ['name', 'unit', 'sale_price', 'stock_quantity', 'min_threshold', 'shelf_life_days'],
     {'category': ('categories', True)}, [], 'name', ['created_at']),
    ('batches', Batch, ['quantity', 'initial_quantity', 'code', 'status', 'purchase_price', 'expiry_date',
                        'qr_code_path'],
     {'article': ('articles', True), 'supplier': ('suppliers', False)}, [], None, ['received_at']),
    ('movements', Movement, ['user_name', 'type', 'quantity', 'motive'],
     {'article': ('articles', True), 'batch': ('batches', False)}, ['user'], None, ['created_at']),
    ('deliveries', Delivery, ['reference', 'delivered_at', 'status', 'lines'],
     {'supplier': ('suppliers', False)}, ['validated_by'], None, ['created_at']),
    ('alerts', Alert, ['type', 'message', 'read'], {'article': ('articles', False)}, [], None, ['created_at']),
]

STOCK_MODELS = [model for _, model, *_ in TABLES]


def stock_is_empty():
    return not any(model.objects.exists() for model in STOCK_MODELS)


def _parse_date_value(model, field, value):
    """auto_now_add dates come back as text: datetime or date, like the field."""
    if not isinstance(value, str):
        return None
    if model._meta.get_field(field).get_internal_type() == 'DateField':
        return parse_date(value[:10])
    moment = parse_datetime(value)
    if moment is not None and timezone.is_naive(moment):
        moment = timezone.make_aware(moment)
    return moment


class DataRestore:
    """Reads and checks the whole file first (plan), writes only in apply()."""

    def __init__(self, backup):
        self.data = backup.get('data') or {}
        self.branding = backup.get('branding') if isinstance(backup.get('branding'), dict) else {}
        self.exported_at = parse_datetime(str(backup.get('exported_at') or '')) or timezone.now()
        if timezone.is_naive(self.exported_at):
            self.exported_at = timezone.make_aware(self.exported_at)
        self.objects = {}   # table -> [(instance, {date field: value})]
        self.skipped = {}   # table -> count
        self.people = {}    # old user id -> User or None
        self.names = {}     # old user id -> author name seen in movements
        self.batch_article = {}  # batch id -> its article id

    def _person(self, old_id):
        """The account that is this person here, or None.

        1. Linked by the accounts restore (legacy_id = id in the export).
        2. Same id, never restored, and the account already existed when the
           backup was made: same server, same person (e.g. an admin kept by
           RESET). A newer account with that id is someone else.
        """
        if not isinstance(old_id, int) or isinstance(old_id, bool):
            return None
        if old_id not in self.people:
            user = User.objects.filter(legacy_id=old_id).order_by('-id').first()
            if user is None:
                user = User.objects.filter(
                    pk=old_id, legacy_id__isnull=True, created_at__lte=self.exported_at,
                ).first()
            self.people[old_id] = user
        return self.people[old_id]

    def plan(self):
        kept_ids = {}
        for table, model, fields, links, people, unique, dates in TABLES:
            rows = self.data.get(table)
            rows = rows if isinstance(rows, list) else []
            kept_ids[table] = set()
            seen_unique = set()
            self.objects[table] = []
            skipped = 0
            for row in rows:
                obj = self._build(row, model, fields, links, people, kept_ids, unique, seen_unique)
                if obj is None:
                    skipped += 1
                    continue
                kept_ids[table].add(obj.pk)
                if model is Batch:
                    self.batch_article[obj.pk] = obj.article_id
                self.objects[table].append((obj, {d: _parse_date_value(model, d, row.get(d)) for d in dates}))
            if skipped:
                self.skipped[table] = skipped

    def _build(self, row, model, fields, links, people, kept_ids, unique, seen_unique):
        if not isinstance(row, dict):
            return None
        pk = row.get('id')
        if not isinstance(pk, int) or isinstance(pk, bool) or pk < 1:
            return None
        obj = model(pk=pk)
        for field in fields:
            if field in row:
                setattr(obj, field, row[field])
        for field, (parent, required) in links.items():
            parent_id = row.get(field)
            if parent_id in kept_ids[parent]:
                setattr(obj, f'{field}_id', parent_id)
            elif required:
                return None  # its parent isn't in the file (or was skipped)
        for field in people:
            old_id = row.get(field)
            person = self._person(old_id)
            setattr(obj, field, person)
            if person is None and isinstance(old_id, int):
                self.names.setdefault(old_id, '')
                if row.get('user_name'):
                    self.names[old_id] = self.names[old_id] or str(row['user_name'])
        # A movement's batch must belong to its article (API rule): else drop the link.
        if model is Movement and obj.batch_id is not None and self.batch_article.get(obj.batch_id) != obj.article_id:
            obj.batch_id = None
        try:
            obj.full_clean(exclude=[*links, *people], validate_unique=False, validate_constraints=False)
        except ValidationError:
            return None
        if unique:
            key = getattr(obj, unique)
            if key in seen_unique:
                return None
            seen_unique.add(key)
        return obj

    def summary(self):
        missing = [old_id for old_id, user in self.people.items() if user is None]
        names = sorted({self.names.get(i) for i in missing if self.names.get(i)})
        return {
            'counts': {table: len(objs) for table, objs in self.objects.items()},
            'skipped': self.skipped,
            # People the file mentions who have no account here: the app
            # suggests restoring the accounts first.
            'missing_people': {'count': len(missing), 'names': names[:5]},
            'branding': self._branding_name(),
        }

    def _branding_name(self):
        name = self.branding.get('name')
        return str(name).strip()[:120] if self.branding.get('is_custom') and name else None

    @transaction.atomic
    def apply(self):
        for table, model, *_rest, dates in TABLES:
            pairs = self.objects[table]
            if not pairs:
                continue
            instances = [obj for obj, _ in pairs]
            model.objects.bulk_create(instances, batch_size=500)
            # bulk_create stamped "now" on auto_now_add dates: put the real ones back.
            if dates:
                for obj, values in pairs:
                    for date_field, value in values.items():
                        if value is not None:
                            setattr(obj, date_field, value)
                model.objects.bulk_update(instances, dates, batch_size=500)
        # Next ids start after the restored ones (PostgreSQL sequences).
        with connection.cursor() as cursor:
            for sql in connection.ops.sequence_reset_sql(no_style(), STOCK_MODELS):
                cursor.execute(sql)
        name = self._branding_name()
        if name:
            branding = Branding.get_solo()
            branding.restaurant_name = name
            branding.save()