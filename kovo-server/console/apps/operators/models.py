import hashlib
import secrets

from django.contrib.auth.models import AbstractBaseUser, BaseUserManager
from django.db import models, transaction

from . import totp

# Recovery codes use the same characters as activation keys: no 0/O, no 1/I.
_RECOVERY_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ'
RECOVERY_CODE_COUNT = 10


def _normalize_recovery(code):
    return ''.join(ch for ch in str(code or '').upper() if ch.isalnum())


def _recovery_hash(code):
    return hashlib.sha256(_normalize_recovery(code).encode()).hexdigest()


class OperatorManager(BaseUserManager):
    def create_operator(self, email, name, password):
        operator = self.model(email=self.normalize_email(email).lower(), name=name, totp_secret=totp.new_secret())
        operator.set_password(password)
        operator.save(using=self._db)
        return operator


class Operator(AbstractBaseUser):
    """Someone of the platform team. Created on the server with
    `manage.py operator create`; there's no sign-up page."""

    email = models.EmailField(max_length=150, unique=True)
    name = models.CharField(max_length=100)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    # 2-factor sign-in, required for everyone: the authenticator app's secret,
    # the last 30-second step used (so a code works once), and the one-time
    # recovery codes. Only the codes' SHA-256 is kept, never the codes.
    totp_secret = models.CharField(max_length=64)
    totp_last_step = models.BigIntegerField(default=0)
    recovery_codes = models.JSONField(default=list, blank=True)

    objects = OperatorManager()

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['name']

    class Meta:
        db_table = 'operators'

    def __str__(self):
        return self.name

    def use_code(self, code, now=None):
        """True if `code` is the authenticator's current code, used for the
        first time. Concurrent tries with the same code: only one wins."""
        step = totp.matching_step(self.totp_secret, code, now=now)
        if step is None or step <= self.totp_last_step:
            return False
        won = type(self).objects.filter(pk=self.pk, totp_last_step__lt=step).update(totp_last_step=step)
        if won:
            self.totp_last_step = step
        return bool(won)

    def new_recovery_codes(self):
        """Replaces the recovery codes. Returns the new ones, shown once."""
        codes = []
        for _ in range(RECOVERY_CODE_COUNT):
            raw = ''.join(secrets.choice(_RECOVERY_ALPHABET) for _ in range(10))
            codes.append(f'{raw[:5]}-{raw[5:]}')
        self.recovery_codes = [_recovery_hash(code) for code in codes]
        self.save(update_fields=['recovery_codes'])
        return codes

    def use_recovery_code(self, code):
        """True once per recovery code: a used code is removed."""
        digest = _recovery_hash(code)
        if len(_normalize_recovery(code)) != 10:
            return False
        with transaction.atomic():
            row = type(self).objects.select_for_update().get(pk=self.pk)
            if digest not in row.recovery_codes:
                return False
            row.recovery_codes = [h for h in row.recovery_codes if h != digest]
            row.save(update_fields=['recovery_codes'])
            self.recovery_codes = row.recovery_codes
        return True
