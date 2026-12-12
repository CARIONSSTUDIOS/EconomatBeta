"""The 6-digit codes of an authenticator app (TOTP, RFC 6238).

Any authenticator works: Google Authenticator, Microsoft Authenticator,
1Password, Aegis... The operator adds the secret once, by typing it or by
scanning the `otpauth://` link as a QR code. A code changes every 30 seconds,
and the console accepts the one before and after it, for a phone whose clock
is a little off. Each code works only once (the operator's `totp_last_step`).
"""
import base64
import hashlib
import hmac
import secrets
import struct
import time
from urllib.parse import quote

STEP_SECONDS = 30
DIGITS = 6


def new_secret():
    """160 random bits, as authenticator apps expect them (base32)."""
    return base64.b32encode(secrets.token_bytes(20)).decode().rstrip('=')


def code_at(secret, step, digits=DIGITS):
    key = base64.b32decode(secret + '=' * (-len(secret) % 8))
    digest = hmac.new(key, struct.pack('>Q', step), hashlib.sha1).digest()
    offset = digest[-1] & 0x0F
    value = struct.unpack('>I', digest[offset:offset + 4])[0] & 0x7FFFFFFF
    return str(value % 10 ** digits).zfill(digits)


def current_step(now=None):
    return int((time.time() if now is None else now) // STEP_SECONDS)


def matching_step(secret, code, now=None, drift=1):
    """The 30-second step this code belongs to, or None if it matches none."""
    code = ''.join(str(code or '').split())
    if len(code) != DIGITS or not code.isdigit():
        return None
    current = current_step(now)
    for step in range(current - drift, current + drift + 1):
        if hmac.compare_digest(code_at(secret, step), code):
            return step
    return None


def setup_link(secret, email, issuer='Kovo console'):
    label = quote(f'{issuer}:{email}')
    return f'otpauth://totp/{label}?secret={secret}&issuer={quote(issuer)}&algorithm=SHA1&digits=6&period=30'


def grouped(secret):
    """The secret in groups of 4, easier to type into the app."""
    return ' '.join(secret[i:i + 4] for i in range(0, len(secret), 4))
