"""From a web backup to the two version 2 files (plan §4.3).

The web makes one backup file per restaurant (`economat-tenant-backup`,
version 1, written by apps/system/backup.py in the web project). The
restaurant server restores two files, the accounts then the data
(shared/backup/README.md). This module turns the first into the second, and
notes everything it had to change on the way, for the report.

Pure Python, no Django: it reads nothing but the file it's given.
"""
import base64
import binascii
import copy
import hashlib
import itertools
import json
import math
import re
from collections import defaultdict
from datetime import date, datetime, timezone
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation
from zoneinfo import ZoneInfo

from report import Report

TOOL = 'backup_migrator 1.0'
WEB_APP, WEB_VERSION = 'economat-tenant-backup', 1
WEB_TABLES = ('users', 'memberships', 'storage_locations', 'categories', 'suppliers', 'articles', 'batches',
              'deliveries', 'movements', 'alerts', 'branding')

# The server's rights and role defaults (server/apps/accounts/permissions.py).
# The server's tests check these copies.
RIGHTS = ['manage_users', 'approve_accounts', 'edit_stock', 'edit_lots', 'edit_thresholds',
          'edit_expiration_dates', 'validate_deliveries', 'view_all_alerts', 'manage_categories',
          'view_history', 'view_prices']
ROLE_DEFAULTS = {
    'admin': RIGHTS,
    'econome': ['edit_stock', 'edit_lots', 'edit_thresholds', 'edit_expiration_dates', 'validate_deliveries',
                'view_all_alerts', 'manage_categories', 'view_history', 'view_prices'],
    'cook': ['edit_stock'],
}
MOVEMENT_TYPES = ('entry', 'kitchen_exit', 'loss', 'deletion', 'correction')
GOES_OUT = ('kitchen_exit', 'loss', 'deletion')
# What the server generates; other codes are kept so their labels still scan.
CODE_PATTERN = re.compile(r'^[A-Z0-9][A-Z0-9-]{1,39}$')
# The server's limits for avatars (server/apps/accounts/photos.py).
PHOTO_MAX_BYTES = 400 * 1024
PHOTO_SIDES = (16, 1024)
JPEG_SIZE_MARKERS = {0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF}
EMAIL_PATTERN = re.compile(
    r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*"
    r'@([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z0-9-]{2,63}$')

# Written in French, like everything else the restaurants read.
UNKNOWN_SUPPLIER = 'Fournisseur inconnu (ancien système)'
SYSTEM_NAME = 'Reprise des données'
GAP_NOTE = "Écart repris de l'ancien système"
DRAFT_NOTE = {'draft': "Brouillon sur l'ancien système", 'cancelled': "Annulée sur l'ancien système"}
# On a movement whose lot the web deleted: the lot, and what it held, aren't known.
UNKNOWN_LOT = 'deleted_lot'
GAP = 'history_gap'


class NotAWebBackup(ValueError):
    pass


# ---- reading values --------------------------------------------------------

def _int(value, default=0, minimum=0):
    if isinstance(value, bool):
        return default
    if isinstance(value, float) and value.is_integer():
        value = int(value)
    if isinstance(value, str) and value.strip().isdigit():
        value = int(value.strip())
    return value if isinstance(value, int) and value >= minimum else default


def _id(value):
    return value if isinstance(value, int) and not isinstance(value, bool) and value > 0 else None


def _text(value, limit):
    return str(value).strip()[:limit] if value is not None else ''


def _moment(value):
    if not isinstance(value, str) or not value:
        return None
    try:
        moment = datetime.fromisoformat(value)
    except ValueError:
        return None
    return moment if moment.tzinfo else moment.replace(tzinfo=timezone.utc)


def _iso(moment):
    return moment.isoformat() if moment else None


def _day(value):
    if not isinstance(value, str):
        return None
    try:
        return date.fromisoformat(value[:10]).isoformat()
    except ValueError:
        return None


def _price(value):
    """A price as the web's database kept it: 2 decimals, never negative."""
    try:
        number = Decimal(str(value if value is not None else '0').strip() or '0')
    except InvalidOperation:
        return None
    if not number.is_finite() or number < 0 or number >= Decimal('1e8'):
        return None
    return str(number.quantize(Decimal('0.01'), rounding=ROUND_HALF_UP))


def _js_number(value, fallback):
    """JavaScript's Number(value), as the web's label settings read it."""
    if value is None:
        return 0.0
    if isinstance(value, bool):
        return float(value)
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, str):
        text = value.strip()
        if not text:
            return 0.0
        try:
            number = float(text)
        except ValueError:
            return fallback
        return number if number == number and abs(number) != float('inf') else fallback
    return fallback


def _js_round(number):
    return math.floor(number + 0.5)


def _jpeg_size(raw):
    i = 2
    while i + 9 < len(raw):
        if raw[i] != 0xFF:
            return None
        marker = raw[i + 1]
        if marker in JPEG_SIZE_MARKERS:
            return int.from_bytes(raw[i + 7:i + 9], 'big'), int.from_bytes(raw[i + 5:i + 7], 'big')
        if marker == 0xFF:
            i += 1
        elif marker in (0x01, 0xD8) or 0xD0 <= marker <= 0xD7:
            i += 2
        else:
            i += 2 + int.from_bytes(raw[i + 2:i + 4], 'big')
    return None


def photo_problem(value):
    """Why the server would refuse this avatar, or None. The server checks
    it again, and cleans it, when it restores the accounts."""
    if not isinstance(value, str) or not value.startswith('data:image/'):
        return 'a link to an image elsewhere, which the new system never loads'
    header, _, payload = value.partition(',')
    try:
        raw = base64.b64decode(payload, validate=True) if ';base64' in header else b''
    except (binascii.Error, ValueError):
        raw = b''
    if len(raw) > PHOTO_MAX_BYTES:
        return 'larger than 400 KB'
    if raw.startswith(b'\x89PNG\r\n\x1a\n') and raw[12:16] == b'IHDR':
        size = int.from_bytes(raw[16:20], 'big'), int.from_bytes(raw[20:24], 'big')
    elif raw.startswith(b'\xff\xd8\xff'):
        size = _jpeg_size(raw)
    else:
        return 'not a JPEG or PNG picture'
    if size is None:
        return 'a damaged picture'
    low, high = PHOTO_SIDES
    if not all(low <= side <= high for side in size):
        return f'{size[0]} × {size[1]} pixels ({low} to {high} a side)'
    return None


def unique(value, taken, limit, ignore_case=False, sep=' ({})'):
    """value, or value (2), (3)...: the first one not in `taken`, which it joins."""
    key = value.lower() if ignore_case else value
    n = 1
    candidate = value
    while key in taken:
        n += 1
        suffix = sep.format(n)
        candidate = value[:limit - len(suffix)].rstrip(' -') + suffix
        key = candidate.lower() if ignore_case else candidate
    taken.add(key)
    return candidate


# ---- the file ----------------------------------------------------------------

def read_web_backup(payload):
    """The web file, checked as the web's own restore checks it."""
    if isinstance(payload, dict) and isinstance(payload.get('header'), dict) and \
            str(payload['header'].get('format', '')).startswith('kovo-'):
        raise NotAWebBackup('This is already a version 2 file: restore it as it is.')
    if not isinstance(payload, dict) or payload.get('app') != WEB_APP or payload.get('version') != WEB_VERSION:
        raise NotAWebBackup(f'Not a web backup ({WEB_APP}, version {WEB_VERSION}).')
    restaurant = payload.get('restaurant')
    if not isinstance(restaurant, dict) or not isinstance(restaurant.get('slug'), str) or \
            not isinstance(restaurant.get('name'), str) or _moment(payload.get('exported_at')) is None:
        raise NotAWebBackup('The file has no restaurant or no export date.')
    data, counts = payload.get('data'), payload.get('counts')
    if not isinstance(data, dict) or not isinstance(counts, dict):
        raise NotAWebBackup('The file has no data.')
    for table in WEB_TABLES:
        rows = data.get(table)
        if not isinstance(rows, list):
            raise NotAWebBackup(f'The file is incomplete: "{table}" is missing.')
        if counts.get(table) != len(rows):
            raise NotAWebBackup(f'The file was damaged or edited: "{table}" has {len(rows)} rows, '
                                f'its count says {counts.get(table)}.')
        seen = set()
        for row in rows:
            if not isinstance(row, dict) or _id(row.get('id')) is None or row['id'] in seen:
                raise NotAWebBackup(f'The file was damaged or edited: a row of "{table}" has no id, or a repeated one.')
            seen.add(row['id'])
    return payload


def canonical_bytes(content):
    return json.dumps(content, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode('utf-8')


def fingerprint(file):
    """The server's fingerprint (server/apps/backup/fileformat.py)."""
    content = copy.deepcopy(file)
    content.get('header', {}).pop('sha256', None)
    return hashlib.sha256(canonical_bytes(content)).hexdigest()


def make_file(kind, body_key, body, header):
    counts = {key: len(rows) for key, rows in body.items() if isinstance(rows, list)} \
        if isinstance(body, dict) else {body_key: len(body)}
    file = {'header': {**header, 'format': kind, 'version': 2, 'counts': counts}, body_key: body}
    file = json.loads(canonical_bytes(file))
    file['header']['sha256'] = fingerprint(file)
    return file


class Result:
    def __init__(self, slug, accounts, data, report):
        self.slug, self.accounts, self.data, self.report = slug, accounts, data, report


def convert(payload, restaurant_id=None, time_zone='Africa/Dakar', now=None):
    web = read_web_backup(payload)
    return Converter(web, restaurant_id, ZoneInfo(time_zone), now or datetime.now(timezone.utc)).run()


# ---- the conversion --------------------------------------------------------------

class Converter:
    def __init__(self, web, restaurant_id, zone, now):
        self.web = web
        self.rows = web['data']
        self.slug = web['restaurant']['slug']
        self.web_name = web['restaurant']['name'].strip() or self.slug
        self.exported_at = _moment(web['exported_at'])
        self.restaurant_id = restaurant_id or f'web:{self.slug}'
        self.zone = zone
        self.now = now
        self.report = Report(self.slug, self.web_name, self.restaurant_id, web['exported_at'])
        for table in WEB_TABLES:
            self.report.count_in(table, len(self.rows[table]))
        self.taken = defaultdict(set)   # names already used, per table, without case
        self.code_taken = set()         # lot codes already used

    def local_day(self, moment):
        return moment.astimezone(self.zone).date().isoformat()

    def run(self):
        accounts = self.accounts()
        data = {
            'settings': self.settings(),
            'locations': self.locations(),
            'categories': self.categories(),
            'suppliers': self.suppliers(),
            'articles': self.articles(),
        }
        data['deliveries'] = self.deliveries(data['suppliers'])
        data['lots'], data['movements'] = self.lots_and_movements()
        data['audit'] = [{
            'at': _iso(self.now), 'actor_id': None, 'actor_name': SYSTEM_NAME,
            'action': 'backup.converted_from_web', 'target_type': 'restaurant', 'target_id': self.slug[:40],
            'target_label': self.web_name[:150],
            'details': {'tool': TOOL, 'web_exported_at': self.web['exported_at'],
                        'web_counts': {t: len(self.rows[t]) for t in WEB_TABLES}},
        }]
        self.report.alerts = len(self.rows['alerts'])
        header = {'restaurant_id': self.restaurant_id, 'restaurant_name': self.web_name,
                  'created_at': _iso(self.exported_at), 'server_version': TOOL}
        accounts_file = make_file('kovo-accounts', 'accounts', accounts, header)
        data_file = make_file('kovo-data', 'data', data, header)
        self.report.finish(accounts_file, data_file)
        return Result(self.slug, accounts_file, data_file, self.report)

    # ---- people ----

    def accounts(self):
        out, seen = [], set()
        self.people = {}  # web user id -> name, for everyone in the accounts file
        for user in sorted(self.rows['users'], key=lambda u: u['id']):
            email = _text(user.get('email'), 150).lower()
            name = _text(user.get('name'), 100) or email.split('@')[0]
            role = user.get('role')
            if not email or email in seen or role not in ROLE_DEFAULTS:
                self.report.add('accounts_skipped', f'{name or user["id"]} <{email or "no e-mail"}>'
                                + (': the same e-mail as another account' if email in seen else
                                   ': no e-mail' if not email else f': unknown role "{role}"'))
                continue
            seen.add(email)
            if not EMAIL_PATTERN.match(email):
                self.report.add('accounts_email', f'{name} <{email}>')
            status = user.get('status') or 'active'
            if status == 'rejected':
                outcome = 'rejected'
            elif status == 'disabled' or user.get('is_active') is False:
                status = outcome = 'disabled'
            else:
                outcome = 'to_restore'
                status = 'pending' if status == 'pending' else 'active'
            self.report.account(outcome, name)
            rights = user.get('permissions') if isinstance(user.get('permissions'), list) else []
            kept = list(dict.fromkeys(r for r in rights if r in RIGHTS))
            dropped = sorted({str(r) for r in rights if r not in RIGHTS})
            if dropped:
                self.report.add('rights_dropped', f'{name}: {", ".join(dropped)}')
            if rights and not kept and role != 'admin':
                self.report.add('rights_defaults', f'{name} ({role}): {", ".join(ROLE_DEFAULTS[role])}')
            photo = user.get('photo_url') or None
            problem = photo_problem(photo) if photo else None
            if problem:
                self.report.add('photos_dropped', f'{name}: {problem}')
                photo = None
            out.append({'id': user['id'], 'name': name, 'email': email, 'role': role, 'status': status,
                        'permissions': kept, 'created_at': _iso(_moment(user.get('created_at'))),
                        'photo': photo or None})
            self.people[user['id']] = name
        self.report.count_out('accounts', len(out))
        return out

    def person(self, user_id, name, table):
        """(account id, name) for a line of history. Someone who isn't in the
        accounts file any more (removed from this restaurant, or deleted) is
        no longer linked; the name stays on the line."""
        name = _text(name, 100)
        if user_id is None:
            if name:
                self.report.deleted_account(name, table)
            return None, name
        if user_id in self.people:
            return user_id, name or self.people[user_id]
        self.report.unlinked(name or f'#{user_id}', table)
        return None, name

    # ---- settings and the catalogue ----

    def settings(self):
        branding = self.rows['branding'][0] if self.rows['branding'] else {}
        name = _text(branding.get('restaurant_name'), 120) or self.web_name[:120]
        raw = branding.get('label_format') if isinstance(branding.get('label_format'), dict) else {}

        def number(key, fallback):
            return _js_number(raw[key], fallback) if key in raw else fallback

        # The web's normalizeLabelFormat (src/lib/label-format.ts), then the server's names.
        # Never set on the web: its default sheet, a4-4.
        preset = raw.get('presetId') if isinstance(raw.get('presetId'), str) and raw.get('presetId').strip() else \
            'custom' if raw else 'a4-4'
        label = {
            'preset_id': preset.strip()[:20],
            'columns': min(3, max(1, _js_round(number('columns', 2)))),
            'rows': min(6, max(1, _js_round(number('rows', 2)))),
            'margin_mm': round(min(30.0, max(8.0, float(number('marginMm', 12)))), 1),
            'gutter_mm': round(min(15.0, max(0.0, float(number('gutterMm', 2.6)))), 1),
        }
        self.report.settings = {'branding_name': bool(_text(branding.get('restaurant_name'), 120))}
        return {
            'name': name,
            # The web showed F CFA everywhere.
            'currency': {'code': 'XOF', 'symbol': 'F CFA', 'decimals': 0, 'position': 'after'},
            'label_format': label,
        }

    def locations(self):
        out, codes = [], set()
        self.location_ids = set()
        for row in sorted(self.rows['storage_locations'], key=lambda r: r['id']):
            name = _text(row.get('name'), 60) or f'Emplacement {row["id"]}'
            wanted = _text(row.get('code'), 40).upper() or f'ZN-{row["id"]}'
            code = unique(wanted, codes, 40, sep='-{}')
            if code != wanted:
                self.report.add('location_codes', f'{name}: {wanted} → {code} (another location has {wanted}: '
                                'print its label again)')
            out.append({'id': row['id'], 'name': name, 'code': code,
                        'created_at': _iso(_moment(row.get('created_at')))})
            self.location_ids.add(row['id'])
        self.report.count_out('locations', len(out))
        return out

    LABELS = {'categories': 'category', 'suppliers': 'supplier', 'articles': 'product'}

    def named(self, table, row, limit, fallback):
        name = _text(row.get('name'), limit) or fallback
        unique_name = unique(name, self.taken[table], limit, ignore_case=True)
        if unique_name != name:
            self.report.add('renamed', f'{self.LABELS[table]} "{name}" → "{unique_name}"')
        return unique_name

    def categories(self):
        out = []
        self.category_ids = {}
        for row in sorted(self.rows['categories'], key=lambda r: r['id']):
            name = self.named('categories', row, 50, f'Catégorie {row["id"]}')
            mode = row.get('mode')
            if mode not in ('standard', 'fefo'):
                self.report.add('category_mode', f'{name}: "{mode}" → standard')
            auto = row.get('auto_expiration_days')
            out.append({
                'id': row['id'], 'name': name, 'mode': 'fefo' if mode == 'fefo' else 'standard',
                'default_threshold': _int(row.get('default_threshold')),
                'critical_threshold': _int(row.get('critical_threshold')),
                'soon_expires_days': _int(row.get('soon_expires_days')),
                'auto_expiration_days': _int(auto, default=None) if auto is not None else None,
                'created_at': None,
            })
            self.category_ids[row['id']] = out[-1]
        self.report.count_out('categories', len(out))
        return out

    def suppliers(self):
        out = []
        self.supplier_ids = set()
        for row in sorted(self.rows['suppliers'], key=lambda r: r['id']):
            name = self.named('suppliers', row, 100, f'Fournisseur {row["id"]}')
            email = _text(row.get('email'), 150)
            if email and not EMAIL_PATTERN.match(email):
                self.report.add('supplier_email', f'{name}: "{email}"')
                email = ''
            out.append({'id': row['id'], 'name': name, 'phone': _text(row.get('phone'), 30),
                        'contact': _text(row.get('contact'), 100), 'email': email,
                        'is_active': row.get('is_active') is not False,
                        'created_at': _iso(_moment(row.get('created_at')))})
            self.supplier_ids.add(row['id'])
        self.report.count_out('suppliers', len(out))
        return out

    def articles(self):
        out = []
        self.article_ids = {}
        for row in sorted(self.rows['articles'], key=lambda r: r['id']):
            name = self.named('articles', row, 100, f'Produit {row["id"]}')
            category = self.category_ids.get(row.get('category'))
            if category is None:
                self.report.add('articles_skipped', f'{name}: its category is missing from the file')
                continue
            own = _int(row.get('shelf_life_days'), default=None)
            auto = category['auto_expiration_days']
            if own is not None and own != auto:
                self.report.add('shelf_life', f'{name}: {own} days; its category "{category["name"]}" suggests '
                                + (f'{auto} days' if auto is not None else 'nothing'))
            if (_price(row.get('sale_price')) or '0.00') != '0.00':
                self.report.sale_prices += 1
            location = row.get('storage_location')
            out.append({'id': row['id'], 'name': name, 'category': row['category'],
                        'unit': _text(row.get('unit'), 20) or 'portion',
                        'min_threshold': _int(row.get('min_threshold')),
                        'storage_location': location if location in self.location_ids else None,
                        'created_at': _iso(_moment(row.get('created_at')))})
            self.article_ids[row['id']] = out[-1]
        self.report.count_out('articles', len(out))
        return out

    # ---- deliveries ----

    def deliveries(self, suppliers):
        out, references = [], set()
        self.delivery_rows = {}  # delivery id -> (output row, web row)
        unknown_supplier = None
        for row in sorted(self.rows['deliveries'], key=lambda r: r['id']):
            created = _moment(row.get('created_at')) or self.exported_at
            wanted = _text(row.get('reference'), 60).upper() or f'LIV-{row["id"]}'
            reference = unique(wanted, references, 60, sep='-{}')
            if reference != wanted:
                self.report.add('references', f'{wanted} of {self.local_day(created)} → {reference}')
            supplier = row.get('supplier')
            if supplier not in self.supplier_ids:
                if unknown_supplier is None:
                    unknown_supplier = max(self.supplier_ids | {0}) + 1
                    suppliers.append({'id': unknown_supplier,
                                      'name': unique(UNKNOWN_SUPPLIER, self.taken['suppliers'], 100, ignore_case=True),
                                      'phone': '', 'contact': '', 'email': '', 'is_active': False,
                                      'created_at': _iso(created)})
                    self.report.count_out('suppliers', len(suppliers))
                self.report.add('no_supplier', f'{reference} of {self.local_day(created)}')
                supplier = unknown_supplier
            delivered = _day(row.get('delivered_at'))
            if delivered is None:
                delivered = self.local_day(created)
                self.report.add('no_date', f'{reference}: {delivered}')
            note = DRAFT_NOTE.get(row.get('status'), '')
            if note:
                self.report.add('delivery_status', f'{reference}: {row.get("status")}')
            user, name = self.person(_id(row.get('validated_by')), '', 'deliveries')
            out.append({'id': row['id'], 'reference': reference, 'supplier': supplier, 'delivered_at': delivered,
                        'note': note, 'validated_by': user, 'validated_by_name': name, 'created_at': _iso(created)})
            self.delivery_rows[row['id']] = (out[-1], row)
        self.report.count_out('deliveries', len(out))
        return out

    # ---- lots and their history ----

    def lots_and_movements(self):
        lots = {}         # id -> output lot
        entries = {}      # rebuilt lot id -> (delivery reference, product, portions, when recorded)
        by_line = {}      # web lot id -> (delivery id, its line)
        for delivery_id, (delivery, row) in sorted(self.delivery_rows.items()):
            for line in row.get('lines') if isinstance(row.get('lines'), list) else []:
                batch = _id(line.get('batch')) if isinstance(line, dict) else None
                if batch is not None and batch not in by_line:
                    by_line[batch] = (delivery_id, line)

        for row in self.rows['batches']:
            article = self.article_ids.get(row.get('article'))
            if article is None:
                self.report.add('lots_skipped', f'lot {row["id"]}: its product is missing from the file')
                continue
            price = _price(row.get('purchase_price'))
            if price is None:
                self.report.add('prices', f'lot {row["id"]}: "{row.get("purchase_price")}" → 0')
            quantity = _int(row.get('quantity'))
            initial = _int(row.get('initial_quantity'))
            if initial == 0 and quantity > 0:
                self.report.initial_fixed += 1
            if row.get('status') == 'reserve':
                self.report.reserve += 1
            delivery_id = by_line.get(row['id'], (None, None))[0]
            lots[row['id']] = {
                'id': row['id'], 'article': article['id'],
                'supplier': row.get('supplier') if row.get('supplier') in self.supplier_ids else None,
                'delivery': delivery_id, 'code': row.get('code'), 'quantity': quantity,
                # The web shows a lot with no first quantity as holding its quantity from the start.
                'initial_quantity': initial or quantity, 'purchase_price': price or '0.00',
                'expiry_date': _day(row.get('expiry_date')), 'received_at': _day(row.get('received_at')),
                'created_at': self.delivery_rows[delivery_id][0]['created_at'] if delivery_id else None,
                'deleted_at': None,
            }

        # Lots the web deleted: their delivery still lists them.
        recovered = set()
        for batch, (delivery_id, line) in sorted(by_line.items()):
            if batch in lots:
                continue
            delivery, row = self.delivery_rows[delivery_id]
            article = _id(line.get('article'))
            if article not in self.article_ids:
                self.report.add('lines_lost', f'{delivery["reference"]}: {line.get("product_name") or article} '
                                '(the product was deleted)')
                continue
            created = _moment(delivery['created_at'])
            supplier = row.get('supplier')
            quantity = _int(line.get('quantity'))
            lots[batch] = {
                'id': batch, 'article': article, 'supplier': supplier if supplier in self.supplier_ids else None,
                'delivery': delivery_id, 'code': line.get('lot_code'), 'quantity': 0, 'initial_quantity': quantity,
                'purchase_price': _price(line.get('unit_price')) or '0.00',
                'expiry_date': _day(line.get('expiry_date')),
                # The web stamped a lot with the day it was recorded.
                'received_at': self.local_day(created), 'created_at': _iso(created),
                # When the web deleted it isn't known: its last movement, or its arrival.
                'deleted_at': _iso(created),
            }
            recovered.add(batch)
            entries[batch] = (_text(row.get('reference'), 60).upper(), article, quantity, created)
        self.report.recovered = len(recovered)

        self.codes(lots, recovered)
        movements = self.history(lots, recovered, entries)
        for lot in lots.values():
            if lot['received_at'] is None:
                lot['received_at'] = self.local_day(_moment(lot['created_at']) or self.exported_at)
            if lot['created_at'] is None:
                lot['created_at'] = _iso(datetime.combine(date.fromisoformat(lot['received_at']), datetime.min.time(),
                                                          self.zone))
        out = sorted(lots.values(), key=lambda lot: lot['id'])
        self.report.count_out('lots', len(out))
        self.report.count_out('movements', len(movements))
        self.report.stock_and_purchases(out, recovered, self.rows['batches'], self.article_ids)
        return out, movements

    def codes(self, lots, recovered):
        """Every lot keeps the code printed on its label. The web showed and
        printed a lot without a code as LC-<its number>. When two lots share a
        code, the one most likely still on a shelf keeps it: in stock first,
        then used up, then deleted; the most recent first."""
        def priority(lot):
            state = 2 if lot['id'] in recovered else (0 if lot['quantity'] > 0 else 1)
            received = date.fromisoformat(lot['received_at']).toordinal() if lot['received_at'] else 0
            return state, -received, -lot['id']

        for lot in sorted(lots.values(), key=priority):
            given = _text(lot['code'], 40)
            wanted = given.upper() or f'LC-{lot["id"]}'
            if not given:
                self.report.codes_given += 1
            elif not CODE_PATTERN.match(wanted):
                self.report.add('codes_unusual', wanted)
            lot['code'] = unique(wanted, self.code_taken, 40, sep='-{}')
            if lot['code'] != wanted:
                state = 'deleted' if lot['id'] in recovered else ('used up' if lot['quantity'] == 0 else 'in stock')
                self.report.add('codes_shared', f'{wanted}: lot {lot["id"]} ({state}) becomes {lot["code"]}'
                                + ('' if state != 'in stock' else ': print its label again'))

    def history(self, lots, recovered, entries):
        """Every movement on its lot, with what the lot held before and after."""
        known, orphans = defaultdict(list), defaultdict(list)
        self.next_movement = max([row['id'] for row in self.rows['movements']] + [0]) + 1
        for row in self.rows['movements']:
            kind = row.get('type')
            batch = _id(row.get('batch'))
            if kind == 'activation':
                self.report.activations += 1
                continue
            if kind not in MOVEMENT_TYPES:
                self.report.add('movements_skipped', f'movement {row["id"]}: type "{kind}"')
                continue
            moment = _moment(row.get('created_at'))
            article = row.get('article')
            if moment is None or article not in self.article_ids:
                self.report.add('movements_skipped', f'movement {row["id"]}: '
                                + ('no date' if moment is None else 'its product is missing from the file'))
                continue
            user, name = self.person(_id(row.get('user')), row.get('user_name'), 'movements')
            move = {'id': row['id'], 'type': kind, 'article': article, 'lot': None,
                    'quantity': _int(row.get('quantity')), 'lot_quantity_before': 0, 'lot_quantity_after': 0,
                    'note': _text(row.get('motive'), 255), 'details': {}, 'user': user, 'user_name': name,
                    'created_at': _iso(moment), 'at': moment}
            if batch in lots and batch not in recovered:
                if lots[batch]['article'] != article:
                    self.report.add('moved_product', f'movement {row["id"]} of {self.local_day(moment)}: '
                                    f'{self.article_ids[article]["name"]} → '
                                    f'{self.article_ids[lots[batch]["article"]]["name"]}')
                    move['article'] = lots[batch]['article']
                known[batch].append(move)
            else:
                orphans[article].append(move)

        out = []
        for lot_id, moves in sorted(known.items()):
            moves.sort(key=lambda m: (m['at'], m['id']))
            if lots[lot_id]['created_at'] is None:
                lots[lot_id]['created_at'] = _iso(moves[0]['at'])
            out.extend(self.replay_known(lots[lot_id], moves))
        next_lot = max(list(lots) + [0]) + 1
        for article in sorted(orphans):
            moves = sorted(orphans[article], key=lambda m: (m['at'], m['id']))
            mine = {lot_id: entries[lot_id] for lot_id in recovered if lots[lot_id]['article'] == article}
            for move, lot_id in self.match_entries(moves, mine):
                move['lot'] = lot_id
                out.extend(self.apply([move], [move['quantity']], 0))
            rest = [m for m in moves if m['lot'] is None]
            self.report.deleted_history(self.article_ids[article]['name'], len(moves) - len(rest), len(rest))
            if rest:
                # The web no longer says which lot these were on: they stay together, per product.
                lots[next_lot] = {
                    'id': next_lot, 'article': article, 'supplier': None, 'delivery': None,
                    'code': unique(f'LOTS-SUPPRIMES-{article}', self.code_taken, 40, sep='-{}'), 'quantity': 0,
                    'initial_quantity': 0, 'purchase_price': '0.00', 'expiry_date': None,
                    'received_at': self.local_day(rest[0]['at']), 'created_at': _iso(rest[0]['at']),
                    'deleted_at': _iso(rest[-1]['at'])}
                for move in rest:
                    move['lot'] = next_lot
                    move['details'] = {'from_web': UNKNOWN_LOT}
                self.report.buckets += 1
                next_lot += 1
                out.extend(self.replay_from(0, rest))
        for move in out:
            del move['at']
        return sorted(out, key=lambda m: m['id'])

    @staticmethod
    def match_entries(moves, entries):
        """A deleted lot's entry: the delivery recorded it with the lot, so it
        names the delivery's reference, with the line's product and portions,
        within minutes. Only a single fit counts (references can repeat)."""
        taken = set()
        for move in moves:
            if move['type'] != 'entry':
                continue
            fits = [lot_id for lot_id, (reference, _article, quantity, created) in entries.items()
                    if reference == move['note'].upper() and quantity == move['quantity']
                    and abs((created - move['at']).total_seconds()) <= 300 and lot_id not in taken]
            if len(fits) == 1:
                taken.add(fits[0])
                yield move, fits[0]

    def gap_line(self, lot, before, after):
        move = {'id': self.next_movement, 'type': 'correction', 'article': lot['article'], 'lot': lot['id'],
                'quantity': abs(after - before), 'lot_quantity_before': before, 'lot_quantity_after': after,
                'note': GAP_NOTE, 'details': {'from_web': GAP}, 'user': None, 'user_name': SYSTEM_NAME,
                'created_at': _iso(self.exported_at), 'at': self.exported_at}
        self.next_movement += 1
        return move

    @staticmethod
    def effects(moves, signs):
        out, it = [], iter(signs)
        for move in moves:
            q = move['quantity']
            out.append(q if move['type'] == 'entry' else -q if move['type'] in GOES_OUT else next(it) * q)
        return out

    def replay_known(self, lot, moves):
        """A lot still in the file: its history must end at what it holds.
        The web never wrote which way a correction went: the reading that
        adds up is taken (when two fit, the earlier correction goes down).
        A history that can't add up gets one correction line at the move."""
        for move in moves:
            move['lot'] = lot['id']
        final = lot['quantity']
        n = sum(1 for m in moves if m['type'] == 'correction')
        starts_with_entry = moves[0]['type'] == 'entry'
        readings = itertools.product((-1, 1), repeat=n) if n <= 12 else [(-1,) * n]
        best = None
        for signs in readings:
            effects = self.effects(moves, signs)
            start = 0 if starts_with_entry else final - sum(effects)
            low = running = start
            for effect in effects:
                running += effect
                low = min(low, running)
            fiction = abs(running - final) + max(0, -low)
            score = (fiction, sum(1 for s in signs if s > 0))
            if best is None or score < best[0]:
                best = (score, signs, start - min(0, low))
        (fiction, _ups), signs, start = best
        if n:
            self.report.corrections += n
            if fiction:
                self.report.corrections_unsure += n
        out = self.apply(moves, self.effects(moves, signs), start)
        end = out[-1]['lot_quantity_after']
        if starts_with_entry and start:
            self.report.add('gaps', f'{lot["code"]}: {start} more portions went out than came in')
        if end != final:
            self.report.add('gaps', f'{lot["code"]}: the web says {final}, its history adds up to {end}')
            out.append(self.gap_line(lot, end, final))
        return out

    def replay_from(self, start, moves):
        """Movements whose lot isn't known: quantities that add up and never go
        below zero, nothing more (the app shows them as "lot unknown")."""
        effects, running = [], start
        for move in moves:
            q = move['quantity']
            if move['type'] == 'correction':
                effect = -q if running >= q else q
            else:
                effect = q if move['type'] == 'entry' else -q
            running += effect
            effects.append(effect)
        low = running = start
        for effect in effects:
            running += effect
            low = min(low, running)
        return self.apply(moves, effects, start - min(0, low))

    @staticmethod
    def apply(moves, effects, start):
        running = start
        for move, effect in zip(moves, effects):
            move['lot_quantity_before'] = running
            running += effect
            move['lot_quantity_after'] = running
        return moves
