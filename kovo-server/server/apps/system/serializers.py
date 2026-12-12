import re

from django.conf import settings as django_settings

from apps.common.errors import KovoError
from apps.common.parsing import to_int, to_text
from .clock import available_time_zones, local_today
from .models import CurrencyPosition, Language

_CURRENCY_CODE = re.compile(r'^[A-Z]{3}$')
_PREFIX = re.compile(r'^[A-Z0-9]{1,6}$')


def currency_of(obj):
    return {
        'code': obj.currency_code,
        'symbol': obj.currency_symbol,
        'decimals': obj.currency_decimals,
        'position': obj.currency_position,
    }


def public_settings(obj):
    """What the login screen needs, before anyone signs in."""
    return {
        'restaurant': {'id': django_settings.KOVO_RESTAURANT_ID, 'slug': django_settings.KOVO_RESTAURANT_SLUG},
        'name': obj.name,
        'language': obj.language,
        'time_zone': obj.time_zone,
        'today': local_today().isoformat(),
        'currency': currency_of(obj),
        'terms_version': django_settings.KOVO_TERMS_VERSION,
        'session_idle_minutes': int(django_settings.SESSION_IDLE_TIMEOUT.total_seconds() // 60),
        'server_version': django_settings.KOVO_VERSION,
        'min_app_version': django_settings.KOVO_MIN_APP_VERSION,
    }


def full_settings(obj):
    return {
        **public_settings(obj),
        'label_format': obj.effective_label_format,
        'lot_code_prefix': obj.lot_code_prefix,
        'history_retention_days': obj.history_retention_days,
        'support_access': {
            'open': obj.support_access_open,
            'until': obj.support_access_until.isoformat() if obj.support_access_open else None,
            'reason': obj.support_access_reason if obj.support_access_open else '',
        },
        'updated_at': obj.updated_at.isoformat() if obj.updated_at else None,
    }


def _number(value, field, minimum, maximum):
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise KovoError('field_invalid', f'{field} must be a number', field=field)
    if not minimum <= value <= maximum:
        raise KovoError('field_out_of_range', f'{field} must be between {minimum} and {maximum}',
                        field=field, minimum=minimum, maximum=maximum)
    return round(float(value), 1)


def clean_label_format(value):
    """Columns and rows of the label sheet, its margin and the gap between
    labels, in mm (A4). The limits are the web's: under 8 mm most printers
    cut the edge off."""
    if not isinstance(value, dict):
        raise KovoError('field_invalid', 'label_format must be an object', field='label_format')
    preset = to_text(value.get('preset_id', 'custom'), 'label_format.preset_id', 20)
    return {
        'preset_id': preset,
        'columns': to_int(value.get('columns'), 'label_format.columns', minimum=1, maximum=4),
        'rows': to_int(value.get('rows'), 'label_format.rows', minimum=1, maximum=8),
        'margin_mm': _number(value.get('margin_mm'), 'label_format.margin_mm', 8, 30),
        'gutter_mm': _number(value.get('gutter_mm'), 'label_format.gutter_mm', 0, 15),
    }


def apply_changes(obj, data):
    """Checks every field sent before changing any. Returns the changed names."""
    changes = {}
    if 'name' in data:
        changes['name'] = to_text(data['name'], 'name', 120)
    if 'currency' in data:
        currency = data['currency']
        if not isinstance(currency, dict):
            raise KovoError('field_invalid', 'currency must be an object', field='currency')
        code = str(currency.get('code', obj.currency_code)).strip().upper()
        if not _CURRENCY_CODE.match(code):
            raise KovoError('field_invalid', 'currency.code must be 3 letters (ISO 4217)', field='currency.code')
        position = currency.get('position', obj.currency_position)
        if position not in CurrencyPosition.values:
            raise KovoError('field_invalid', 'currency.position must be before or after', field='currency.position')
        changes.update({
            'currency_code': code,
            'currency_symbol': to_text(currency.get('symbol', obj.currency_symbol), 'currency.symbol', 8),
            'currency_decimals': to_int(currency.get('decimals', obj.currency_decimals), 'currency.decimals',
                                        minimum=0, maximum=3),
            'currency_position': position,
        })
    if 'time_zone' in data:
        zone = str(data['time_zone'] or '').strip()
        if zone not in available_time_zones():
            raise KovoError('field_invalid', 'time_zone must be a time zone name, e.g. Africa/Dakar',
                            field='time_zone')
        changes['time_zone'] = zone
    if 'language' in data:
        if data['language'] not in Language.values:
            raise KovoError('field_invalid', 'language must be fr or en', field='language')
        changes['language'] = data['language']
    if 'label_format' in data:
        changes['label_format'] = clean_label_format(data['label_format'])
    if 'lot_code_prefix' in data:
        prefix = str(data['lot_code_prefix'] or '').strip().upper()
        if not _PREFIX.match(prefix):
            raise KovoError('field_invalid', 'lot_code_prefix must be 1 to 6 letters or digits',
                            field='lot_code_prefix')
        changes['lot_code_prefix'] = prefix
    if 'history_retention_days' in data:
        changes['history_retention_days'] = to_int(data['history_retention_days'], 'history_retention_days',
                                                   minimum=30, maximum=3650)
    changed = [field for field, value in changes.items() if getattr(obj, field) != value]
    for field in changed:
        setattr(obj, field, changes[field])
    return changed
