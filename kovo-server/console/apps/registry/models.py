import secrets
from urllib.parse import urlsplit

from django.conf import settings
from django.core.serializers.json import DjangoJSONEncoder
from django.db import models
from django.utils import timezone

_ID_ALPHABET = '23456789abcdefghjkmnpqrstuvwxyz'


def _random_id(prefix, length):
    return prefix + ''.join(secrets.choice(_ID_ALPHABET) for _ in range(length))


def new_restaurant_id():
    return _random_id('r_', 10)


def new_activation_id():
    return _random_id('a_', 16)


class Status(models.TextChoices):
    """
    registered   the owner signed the agreement; nothing exists on the server yet
    provisioned  its database and roles exist (kovoctl install is running, or failed)
    active       its server answers; activation keys work
    suspended    its server is stopped, its data kept; keys are refused
    closed       the contract ended: final export made, deletion after `delete_after`
    deleted      its database and roles are gone; the row stays for the record
    """

    REGISTERED = 'registered', 'Registered'
    PROVISIONED = 'provisioned', 'Provisioned'
    ACTIVE = 'active', 'Active'
    SUSPENDED = 'suspended', 'Suspended'
    CLOSED = 'closed', 'Closed'
    DELETED = 'deleted', 'Deleted'


class Restaurant(models.Model):
    id = models.CharField(primary_key=True, max_length=16, default=new_restaurant_id, editable=False)
    # Its address (<slug>.kovo-app.net) and the name of everything made for it
    # on the server. Never changes once provisioned.
    slug = models.CharField(max_length=20, unique=True)
    name = models.CharField(max_length=120)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.REGISTERED)
    time_zone = models.CharField(max_length=64, default='Africa/Dakar')
    # Kept here, not computed: a restaurant that moves keeps its devices,
    # which ask "where is my restaurant now?".
    url = models.URLField(max_length=200)

    # The first admin. The console creates the account with no password; the
    # owner chooses one, and an operator confirms it was really them (§2.6).
    owner_name = models.CharField(max_length=100)
    owner_email = models.EmailField(max_length=150)
    owner_status = models.CharField(max_length=20, blank=True, default='')
    owner_password_chosen_at = models.DateTimeField(null=True, blank=True)
    owner_confirmed_at = models.DateTimeField(null=True, blank=True)
    owner_confirmed_by = models.CharField(max_length=100, blank=True, default='')

    # Given at provisioning.
    port = models.PositiveIntegerField(null=True, blank=True, unique=True)
    workers = models.PositiveSmallIntegerField(default=2)
    db_name = models.CharField(max_length=63, blank=True, default='')
    db_owner_role = models.CharField(max_length=63, blank=True, default='')
    db_app_role = models.CharField(max_length=63, blank=True, default='')
    # Raising one replaces that key on the restaurant's server (rotation).
    enrol_key_generation = models.PositiveSmallIntegerField(default=1)
    platform_key_generation = models.PositiveSmallIntegerField(default=1)

    # The last check of its server.
    server_version = models.CharField(max_length=40, blank=True, default='')
    migrations_pending = models.BooleanField(null=True, blank=True)
    last_check_at = models.DateTimeField(null=True, blank=True)
    last_check_ok = models.BooleanField(null=True, blank=True)
    last_check_error = models.CharField(max_length=200, blank=True, default='')

    created_at = models.DateTimeField(auto_now_add=True)
    provisioned_at = models.DateTimeField(null=True, blank=True)
    activated_at = models.DateTimeField(null=True, blank=True)
    suspended_at = models.DateTimeField(null=True, blank=True)
    closed_at = models.DateTimeField(null=True, blank=True)
    delete_after = models.DateField(null=True, blank=True)
    deleted_at = models.DateTimeField(null=True, blank=True)
    notes = models.TextField(blank=True, default='')

    class Meta:
        db_table = 'restaurants'
        ordering = ['name']

    def __str__(self):
        return self.name

    @property
    def host(self):
        return urlsplit(self.url).hostname or ''

    @property
    def system_user(self):
        return f'kovo-{self.slug}'

    def latest_agreement(self):
        return self.agreements.order_by('-signed_on', '-id').first()


def default_url(slug):
    return f'https://{slug}.{settings.KOVO_DOMAIN}'


class Agreement(models.Model):
    """The service agreement the owner signed (plan §13.1-§13.2): nothing is
    created for a restaurant before one is recorded, with its signed copy."""

    restaurant = models.ForeignKey(Restaurant, on_delete=models.PROTECT, related_name='agreements')
    version = models.CharField(max_length=20)
    signed_by = models.CharField(max_length=120)
    signed_on = models.DateField()
    document = models.BinaryField()
    document_name = models.CharField(max_length=150)
    document_sha256 = models.CharField(max_length=64)
    recorded_by = models.CharField(max_length=100)
    recorded_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'agreements'


class ActivationKey(models.Model):
    """An enrolment code, not a password (plan §2.2): it only tells a device
    where its restaurant is. Only its keyed hash is stored; the key itself is
    shown once, when it's made."""

    restaurant = models.ForeignKey(Restaurant, on_delete=models.PROTECT, related_name='keys')
    key_hash = models.CharField(max_length=64, unique=True)
    # Its last 4 characters, to tell keys apart in a list.
    hint = models.CharField(max_length=4)
    label = models.CharField(max_length=60, blank=True, default='')
    created_by = models.CharField(max_length=100)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    max_uses = models.PositiveIntegerField(null=True, blank=True)
    uses = models.PositiveIntegerField(default=0)
    last_used_at = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)
    revoked_by = models.CharField(max_length=100, blank=True, default='')

    class Meta:
        db_table = 'activation_keys'
        ordering = ['-created_at']

    def usable(self, now=None):
        now = now or timezone.now()
        return (self.revoked_at is None
                and (self.expires_at is None or self.expires_at > now)
                and (self.max_uses is None or self.uses < self.max_uses))

    @property
    def state(self):
        if self.revoked_at:
            return 'revoked'
        if self.expires_at and self.expires_at <= timezone.now():
            return 'expired'
        if self.max_uses is not None and self.uses >= self.max_uses:
            return 'used up'
        return 'usable'


class Activation(models.Model):
    """A device activated with a key. Its restaurant's server holds the
    device's own credential; this record only lets the device ask "where is my
    restaurant now?" (plan §2.1), with the locate secret it got here."""

    id = models.CharField(primary_key=True, max_length=24, default=new_activation_id, editable=False)
    restaurant = models.ForeignKey(Restaurant, on_delete=models.PROTECT, related_name='activations')
    key = models.ForeignKey(ActivationKey, on_delete=models.SET_NULL, null=True, blank=True,
                            related_name='activations')
    device_name = models.CharField(max_length=60)
    platform = models.CharField(max_length=20)
    app_version = models.CharField(max_length=20, blank=True, default='')
    locate_secret_hash = models.CharField(max_length=64)
    created_at = models.DateTimeField(auto_now_add=True)
    last_located_at = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)
    revoked_by = models.CharField(max_length=100, blank=True, default='')

    class Meta:
        db_table = 'activations'
        ordering = ['-created_at']


class Event(models.Model):
    """One line of the console's own audit log: every action, by whom
    (plan §5.6). Append-only."""

    at = models.DateTimeField(default=timezone.now, db_index=True)
    actor = models.CharField(max_length=100)
    action = models.CharField(max_length=60, db_index=True)
    restaurant = models.ForeignKey(Restaurant, on_delete=models.PROTECT, null=True, blank=True,
                                   related_name='events')
    details = models.JSONField(default=dict, blank=True, encoder=DjangoJSONEncoder)

    class Meta:
        db_table = 'events'
        ordering = ['-at', '-id']

    def save(self, *args, **kwargs):
        if not self._state.adding:
            raise RuntimeError('Events are append-only')
        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):
        raise RuntimeError('Events are append-only')
