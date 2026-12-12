"""Activation keys: KOVO-7F3K-Q9PD-2XWM-HB4T-R8NC (plan §2.2).

- 20 characters after `KOVO-`, in groups of 4: 19 random (95 bits) and a
  check character.
- No look-alikes: neither 0/O nor 1/I is ever used.
- The check character (Luhn mod 32) catches any single wrong character and
  any two neighbours swapped, except "2" and "Z" swapped. A typo is caught on
  the device, before anything is sent; the app runs the same cases from
  shared/activation/key_cases.json (app/test/activation_key_test.dart).
- Stored as an HMAC with a secret pepper: a copy of the console's database
  alone can't be used to try keys.
- Shown once with its QR code, which the app scans.
"""
import hashlib
import hmac
import secrets

import segno

ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ'
PREFIX = 'KOVO'
LENGTH = 20
GROUP = 4


def _check_sum(chars, factor):
    total = 0
    base = len(ALPHABET)
    for char in reversed(chars):
        addend = factor * ALPHABET.index(char)
        factor = 1 if factor == 2 else 2
        total += addend // base + addend % base
    return total


def check_character(body):
    return ALPHABET[(len(ALPHABET) - _check_sum(body, 2) % len(ALPHABET)) % len(ALPHABET)]


def generate():
    body = ''.join(secrets.choice(ALPHABET) for _ in range(LENGTH - 1))
    return display(body + check_character(body))


def display(chars):
    return PREFIX + '-' + '-'.join(chars[i:i + GROUP] for i in range(0, len(chars), GROUP))


def normalize(text):
    """(the 20 characters, None) or (None, problem). The problems, all of
    them typing mistakes a device can show at once:
        length     not 20 characters after KOVO
        character  a character that is never used (0, O, 1, I, a symbol...)
        check      the check character doesn't match: one is mistyped
    """
    chars = ''.join(ch for ch in str(text or '').upper() if ch not in ' -_\t\r\n')
    # A key never contains an O, so a leading KOVO can only be the prefix.
    if chars.startswith(PREFIX):
        chars = chars[len(PREFIX):]
    if len(chars) != LENGTH:
        return None, 'length'
    if any(ch not in ALPHABET for ch in chars):
        return None, 'character'
    if _check_sum(chars, 1) % len(ALPHABET) != 0:
        return None, 'check'
    return chars, None


def digest(chars, pepper):
    return hmac.new(pepper.encode(), chars.encode(), hashlib.sha256).hexdigest()


def link(key, domain):
    """What the QR code holds. The key sits after `#`, which a browser never
    sends: opened on a phone, the activation page fills it in by itself."""
    return f'https://activate.{domain}/#{key}'


def qr_svg(text):
    """The QR code of `text` as inline SVG, for the key page and its print.
    Black on white whatever the page's colors: scanners need that contrast.
    Error correction M at least (segno raises it when that costs no size),
    so a smudged or folded print still reads."""
    return segno.make(text, error='m').svg_inline(scale=5, border=4, dark='#000', light='#fff')
