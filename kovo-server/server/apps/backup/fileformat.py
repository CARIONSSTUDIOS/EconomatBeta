"""Backup files, format version 2 (§4 of the plan).

Two files, restored in this order: the accounts (never any password), then the
data. Each starts with a header: format and version, which restaurant it comes
from, when, from which server version, how many rows, and a SHA-256
fingerprint of everything else in the file. A damaged file is refused.

The fingerprint is computed on the file's content written in one fixed way
(keys sorted, no spaces), so it doesn't depend on how an app or a browser
re-saves the file. Files you download can also be encrypted with a
passphrase by the app or the web before they're saved (see
shared/backup/README.md); the server only ever sees the plain file.
"""
import copy
import hashlib
import json

from django.conf import settings
from django.core.serializers.json import DjangoJSONEncoder
from django.utils import timezone

from apps.common.errors import KovoError
from apps.system.models import RestaurantSettings

ACCOUNTS = 'kovo-accounts'
DATA = 'kovo-data'
VERSION = 2


def canonical_bytes(content):
    return json.dumps(content, sort_keys=True, separators=(',', ':'), ensure_ascii=False,
                      cls=DjangoJSONEncoder).encode('utf-8')


def fingerprint(file):
    content = copy.deepcopy(file)
    content.get('header', {}).pop('sha256', None)
    return hashlib.sha256(canonical_bytes(content)).hexdigest()


def make_file(kind, body_key, body, counts):
    file = {
        'header': {
            'format': kind,
            'version': VERSION,
            'restaurant_id': settings.KOVO_RESTAURANT_ID,
            'restaurant_name': RestaurantSettings.load().name,
            'created_at': timezone.now().isoformat(),
            'server_version': settings.KOVO_VERSION,
            'counts': counts,
        },
        body_key: body,
    }
    # Round-trip through JSON first, so what is fingerprinted is exactly what
    # the client receives (dates and amounts as text).
    file = json.loads(canonical_bytes(file))
    file['header']['sha256'] = fingerprint(file)
    return file


def check_file(file, kind, body_key, confirm_name):
    """The header, once the file is known to be whole and from here (or the
    admin typed the other restaurant's name to confirm)."""
    header = file.get('header') if isinstance(file, dict) else None
    if (not isinstance(header, dict) or header.get('format') != kind or header.get('version') != VERSION
            or body_key not in file):
        raise KovoError('not_a_backup', f'Not a {kind} file (version {VERSION})')
    if not isinstance(header.get('sha256'), str) or fingerprint(file) != header['sha256']:
        raise KovoError('backup_damaged', 'The file is damaged: its fingerprint does not match')
    if header.get('restaurant_id') != settings.KOVO_RESTAURANT_ID:
        name = str(header.get('restaurant_name') or '')
        if str(confirm_name or '').strip().lower() != name.strip().lower() or not name:
            raise KovoError('other_restaurant', 'This file comes from another restaurant: type its name to confirm',
                            status=409, restaurant_name=name)
    return header
