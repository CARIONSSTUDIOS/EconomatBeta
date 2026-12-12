"""What a scanned QR code (or a typed code) points to.

Read forever: the labels already printed, `lecarre://lot/<code>` and
`lecarre://zone/<code>` (§4.4 of the plan). Printed from now on:
`kovo://<restaurant>/lot/<code>` and `kovo://<restaurant>/zone/<code>`, so a
label scanned in the wrong restaurant says which one it belongs to.
"""
import json
import re
from urllib.parse import unquote

from django.conf import settings

_KOVO = re.compile(r'^kovo://([A-Za-z0-9-]+)/(lot|zone)/([^/?#\s]+)', re.IGNORECASE)
_LEGACY = re.compile(r'^lecarre://(lot|zone)/([^/?#\s]+)', re.IGNORECASE)


def parse(value):
    """-> (kind, code): kind is 'lot', 'location', 'any' (a bare code), or
    'other_restaurant' (code = that restaurant's address name), or 'empty'."""
    text = unquote(str(value or '').strip())[:300]
    if not text:
        return 'empty', ''
    if text.startswith('{'):
        # Some scanners hand over a JSON payload.
        try:
            payload = json.loads(text)
        except ValueError:
            payload = None
        if isinstance(payload, dict):
            nested = next((payload[k] for k in ('lotCode', 'code', 'lotId', 'id') if payload.get(k)), None)
            if nested is not None:
                return parse(str(nested))
    match = _KOVO.match(text)
    if match:
        slug, kind, code = match.groups()
        if slug.lower() != settings.KOVO_RESTAURANT_SLUG.lower():
            return 'other_restaurant', slug.lower()
        return ('lot' if kind.lower() == 'lot' else 'location'), code.upper()
    match = _LEGACY.match(text)
    if match:
        kind, code = match.groups()
        return ('lot' if kind.lower() == 'lot' else 'location'), code.upper()
    if '://' in text:
        text = text.rstrip('/').rsplit('/', 1)[-1]
    return 'any', re.sub(r'\s+', '', text).upper()
