"""Reading values from requests. Every bad value becomes a KovoError naming
the field, never a 500."""
import re
import secrets
from datetime import date
from decimal import Decimal, InvalidOperation

from django.utils.dateparse import parse_date, parse_datetime

from .errors import KovoError

# Crockford's alphabet: no I, L, O or U, so a code read aloud or retyped from a
# label can't be mistaken.
CODE_ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'
CODE_PATTERN = re.compile(r'^[A-Z0-9][A-Z0-9-]{1,39}$')


def random_code(length=4):
    return ''.join(secrets.choice(CODE_ALPHABET) for _ in range(length))


def to_int(value, field, minimum=None, maximum=None, required=True, default=None):
    if value is None or value == '':
        if required:
            raise KovoError('field_required', f'{field} is required', field=field)
        return default
    if isinstance(value, bool):
        raise KovoError('field_invalid', f'{field} must be a whole number', field=field)
    try:
        number = int(value)
    except (TypeError, ValueError):
        raise KovoError('field_invalid', f'{field} must be a whole number', field=field)
    if isinstance(value, float) and value != number:
        raise KovoError('field_invalid', f'{field} must be a whole number', field=field)
    if minimum is not None and number < minimum:
        raise KovoError('field_too_small', f'{field} must be at least {minimum}', field=field, minimum=minimum)
    if maximum is not None and number > maximum:
        raise KovoError('field_too_large', f'{field} must be at most {maximum}', field=field, maximum=maximum)
    return number


def to_date(value, field, required=True):
    if value is None or value == '':
        if required:
            raise KovoError('field_required', f'{field} is required', field=field)
        return None
    if isinstance(value, date):
        return value
    parsed = parse_date(str(value)[:10]) if isinstance(value, str) and len(value) >= 10 else None
    if parsed is None:
        raise KovoError('field_invalid', f'{field} must be a date (YYYY-MM-DD)', field=field)
    return parsed


def to_datetime(value, field):
    parsed = parse_datetime(str(value)) if value else None
    if parsed is None:
        raise KovoError('field_invalid', f'{field} must be a date and time (ISO 8601)', field=field)
    return parsed


def to_decimal(value, field, decimals, required=False):
    if value is None or value == '':
        if required:
            raise KovoError('field_required', f'{field} is required', field=field)
        return Decimal('0')
    if isinstance(value, bool):
        raise KovoError('field_invalid', f'{field} must be a number', field=field)
    try:
        number = Decimal(str(value))
    except (InvalidOperation, ValueError):
        raise KovoError('field_invalid', f'{field} must be a number', field=field)
    if not number.is_finite() or number < 0:
        raise KovoError('field_invalid', f'{field} must be zero or more', field=field)
    if number != number.quantize(Decimal(1).scaleb(-decimals)):
        raise KovoError('field_invalid', f'{field} has more than {decimals} decimals', field=field, decimals=decimals)
    if number >= Decimal('1e11'):
        raise KovoError('field_too_large', f'{field} is too large', field=field)
    return number


def to_text(value, field, max_length, required=True):
    text = str(value).strip() if value is not None else ''
    if not text:
        if required:
            raise KovoError('field_required', f'{field} is required', field=field)
        return ''
    if len(text) > max_length:
        raise KovoError('field_too_long', f'{field} is longer than {max_length} characters', field=field,
                        maximum=max_length)
    return text


def to_code(value, field, required=True):
    text = to_text(value, field, 40, required=required).upper()
    if text and not CODE_PATTERN.match(text):
        raise KovoError('code_invalid', f'{field} may only hold letters, digits and -', field=field)
    return text
