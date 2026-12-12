"""What the console does to a restaurant, used by its pages and by the
commands kovoctl runs on the server. Each action writes one event."""
import hashlib
import re
from datetime import timedelta

from django.core.exceptions import ValidationError
from django.db import transaction
from django.db.models import Max
from django.utils import timezone
from django.utils.dateparse import parse_datetime

from . import envfiles, keys, platform, provisioning
from .derived import key_pepper
from .events import record
from .models import ActivationKey, Agreement, Restaurant, Status, default_url

SLUG = re.compile(r'^[a-z][a-z0-9]{1,19}$')
# Taken by the platform itself, or too easily mistaken for it.
RESERVED_SLUGS = {
    'activate', 'admin', 'api', 'app', 'assets', 'cdn', 'console', 'docs', 'help', 'kovo', 'mail',
    'platform', 'static', 'status', 'support', 'www',
}
# Written into a settings file between double quotes: no quote, backslash,
# dollar sign, backtick or line break.
_NAME = re.compile(r'^[^"\\$`\r\n]{2,120}$')
# Contract ended: export, then deletion (plan §13.1: within 30 days).
CLOSED_RETENTION_DAYS = 30


class ActionRefused(Exception):
    pass


def validate_slug(slug):
    if not SLUG.match(slug or ''):
        raise ValidationError('2 to 20 lowercase letters and digits, starting with a letter.')
    if slug in RESERVED_SLUGS:
        raise ValidationError('This address is reserved for the platform.')
    if Restaurant.objects.filter(slug=slug).exists():
        raise ValidationError('Another restaurant already has this address.')


def validate_name(name):
    if not _NAME.match(name or ''):
        raise ValidationError('2 to 120 characters, without " \\ $ ` or line breaks.')


def _check_pdf(uploaded):
    from django.conf import settings

    if uploaded.size > settings.AGREEMENT_MAX_BYTES:
        raise ValidationError('The signed copy is larger than 10 MB.')
    content = uploaded.read()
    if not content.startswith(b'%PDF-'):
        raise ValidationError('The signed copy must be a PDF file.')
    return content


@transaction.atomic
def register(data, signed_copy, operator):
    """A new restaurant, with the owner's signed agreement. Nothing exists on
    the server until kovoctl installs it."""
    validate_slug(data['slug'])
    validate_name(data['name'])
    restaurant = Restaurant.objects.create(
        slug=data['slug'], name=data['name'], time_zone=data['time_zone'], url=default_url(data['slug']),
        owner_name=data['owner_name'], owner_email=data['owner_email'].lower(),
    )
    record_agreement(restaurant, data['agreement_version'], data['signed_by'], data['signed_on'], signed_copy,
                     operator, first=True)
    record(operator, 'restaurant.registered', restaurant, slug=restaurant.slug, owner_email=restaurant.owner_email)
    return restaurant


def record_agreement(restaurant, version, signed_by, signed_on, signed_copy, operator, first=False):
    content = _check_pdf(signed_copy)
    agreement = Agreement.objects.create(
        restaurant=restaurant, version=version, signed_by=signed_by, signed_on=signed_on, document=content,
        document_name=(signed_copy.name or 'agreement.pdf')[-150:],
        document_sha256=hashlib.sha256(content).hexdigest(), recorded_by=str(operator),
    )
    if not first:
        record(operator, 'agreement.recorded', restaurant, version=version, signed_by=signed_by)
    return agreement


def _next_port():
    from django.conf import settings

    highest = Restaurant.objects.aggregate(Max('port'))['port__max']
    return max(settings.KOVO_FIRST_PORT, (highest or 0) + 1)


def _identity(restaurant):
    return {'id': restaurant.id, 'slug': restaurant.slug, 'name': restaurant.name, 'url': restaurant.url,
            'host': restaurant.host, 'port': restaurant.port, 'status': restaurant.status,
            'system_user': restaurant.system_user}


def provision(restaurant, actor):
    """Creates the database and its roles, and returns the settings files'
    content for kovoctl. Nothing secret stays in the console."""
    if restaurant.status != Status.REGISTERED:
        raise ActionRefused(f'Only a registered restaurant can be provisioned (this one is {restaurant.status})')
    if restaurant.latest_agreement() is None:
        raise ActionRefused('Record the signed agreement first')
    with transaction.atomic():
        restaurant = Restaurant.objects.select_for_update().get(pk=restaurant.pk)
        for field, value in provisioning.names_for(restaurant.slug).items():
            setattr(restaurant, field, value)
        restaurant.port = restaurant.port or _next_port()
        restaurant.save()
    passwords = provisioning.create(restaurant)
    restaurant.status = Status.PROVISIONED
    restaurant.provisioned_at = timezone.now()
    restaurant.save(update_fields=['status', 'provisioned_at'])
    record(actor, 'restaurant.provisioned', restaurant, database=restaurant.db_name, port=restaurant.port)
    return {
        'restaurant': _identity(restaurant),
        'env': envfiles.restaurant_env(restaurant, provisioning.new_secret_key(), passwords['app']),
        'owner_env': envfiles.owner_env(restaurant, passwords['owner']),
    }


def settings_update(restaurant):
    """The settings the console can always write again; kovoctl keeps the
    secrets already in the file."""
    if restaurant.status in (Status.REGISTERED, Status.DELETED):
        raise ActionRefused(f'This restaurant has no server ({restaurant.status})')
    return {'restaurant': _identity(restaurant), 'env': envfiles.restaurant_env(restaurant)}


def rotate(restaurant, actor):
    """New database passwords, a new SECRET_KEY (everyone signs in again) and
    new enrolment and platform keys."""
    if restaurant.status not in (Status.PROVISIONED, Status.ACTIVE, Status.SUSPENDED):
        raise ActionRefused(f'Nothing to rotate for a {restaurant.status} restaurant')
    passwords = provisioning.rotate(restaurant)
    restaurant.enrol_key_generation += 1
    restaurant.platform_key_generation += 1
    restaurant.save(update_fields=['enrol_key_generation', 'platform_key_generation'])
    record(actor, 'restaurant.secrets_rotated', restaurant)
    return {
        'restaurant': _identity(restaurant),
        'env': envfiles.restaurant_env(restaurant, provisioning.new_secret_key(), passwords['app']),
        'owner_env': envfiles.owner_env(restaurant, passwords['owner']),
    }


# Which status kovoctl may set, from which: (new status) -> {old: event}
_TRANSITIONS = {
    Status.ACTIVE: {Status.PROVISIONED: 'restaurant.activated', Status.SUSPENDED: 'restaurant.resumed',
                    Status.CLOSED: 'restaurant.reopened'},
    Status.SUSPENDED: {Status.ACTIVE: 'restaurant.suspended'},
    Status.CLOSED: {Status.ACTIVE: 'restaurant.closed', Status.SUSPENDED: 'restaurant.closed'},
}


def set_status(restaurant, new_status, actor, reason=''):
    if restaurant.status == new_status:
        return restaurant
    action = _TRANSITIONS.get(new_status, {}).get(restaurant.status)
    if action is None:
        raise ActionRefused(f'Cannot go from {restaurant.status} to {new_status}')
    now = timezone.now()
    restaurant.status = new_status
    if new_status == Status.ACTIVE:
        restaurant.activated_at = restaurant.activated_at or now
        restaurant.suspended_at = None
        restaurant.closed_at = None
        restaurant.delete_after = None
    elif new_status == Status.SUSPENDED:
        restaurant.suspended_at = now
    elif new_status == Status.CLOSED:
        restaurant.closed_at = now
        restaurant.delete_after = (now + timedelta(days=CLOSED_RETENTION_DAYS)).date()
    restaurant.save()
    record(actor, action, restaurant, reason=reason[:200])
    return restaurant


def teardown(restaurant, actor, early=False):
    """Deletes the restaurant's database and roles for good, and revokes its
    keys and activations. Only once it's closed and its retention is over
    (or `early`, when the owner asked for deletion sooner)."""
    if restaurant.status != Status.CLOSED:
        raise ActionRefused('Close the restaurant first (kovoctl close): its final export is made then')
    if not early and restaurant.delete_after and restaurant.delete_after > timezone.localdate():
        raise ActionRefused(f'Kept until {restaurant.delete_after:%Y-%m-%d} (pass --early if the owner asked)')
    provisioning.drop(restaurant)
    now = timezone.now()
    with transaction.atomic():
        restaurant.keys.filter(revoked_at=None).update(revoked_at=now, revoked_by=str(actor))
        restaurant.activations.filter(revoked_at=None).update(revoked_at=now, revoked_by=str(actor))
        restaurant.status = Status.DELETED
        restaurant.deleted_at = now
        restaurant.save(update_fields=['status', 'deleted_at'])
        record(actor, 'restaurant.deleted', restaurant, database=restaurant.db_name, early=early)
    return {'restaurant': _identity(restaurant)}


def create_key(restaurant, operator, label='', expires_at=None, max_uses=None):
    """Returns (the stored key, the key itself). The key is shown once."""
    if restaurant.status not in (Status.PROVISIONED, Status.ACTIVE):
        raise ActionRefused('Keys can only be made for a provisioned or active restaurant')
    plain = keys.generate()
    chars, _ = keys.normalize(plain)
    stored = ActivationKey.objects.create(
        restaurant=restaurant, key_hash=keys.digest(chars, key_pepper()), hint=chars[-4:], label=label,
        created_by=str(operator), expires_at=expires_at, max_uses=max_uses,
    )
    record(operator, 'key.created', restaurant, key=stored.hint, label=label,
           expires_at=expires_at.isoformat() if expires_at else None, max_uses=max_uses)
    return stored, plain


def revoke_key(stored, operator):
    if stored.revoked_at is None:
        stored.revoked_at = timezone.now()
        stored.revoked_by = str(operator)
        stored.save(update_fields=['revoked_at', 'revoked_by'])
        record(operator, 'key.revoked', stored.restaurant, key=stored.hint)


def revoke_activation(activation, operator):
    """Stops the device's "where is my restaurant now?", and revokes its
    credential on the restaurant's server, which signs it out at once.
    Returns the server's error, if it couldn't be reached."""
    if activation.revoked_at is None:
        activation.revoked_at = timezone.now()
        activation.revoked_by = str(operator)
        activation.save(update_fields=['revoked_at', 'revoked_by'])
        record(operator, 'activation.revoked', activation.restaurant, activation=activation.id,
               device=activation.device_name)
    try:
        platform.revoke_device(activation.restaurant, activation.id, str(operator))
    except platform.PlatformError as exc:
        if exc.code != 'device_not_found':
            return exc
    return None


def check_server(restaurant):
    """Asks the restaurant's server how it is, and keeps the answer."""
    restaurant.last_check_at = timezone.now()
    try:
        answer = platform.status(restaurant)
    except platform.PlatformError as exc:
        restaurant.last_check_ok = False
        restaurant.last_check_error = f'{exc.code}: {exc.detail}'[:200]
        restaurant.save(update_fields=['last_check_at', 'last_check_ok', 'last_check_error'])
        raise
    restaurant.last_check_ok = True
    restaurant.last_check_error = ''
    restaurant.server_version = str(answer.get('server_version') or '')[:40]
    restaurant.migrations_pending = bool(answer.get('migrations_pending'))
    restaurant.save(update_fields=['last_check_at', 'last_check_ok', 'last_check_error', 'server_version',
                                   'migrations_pending'])
    return answer


def _keep_owner(restaurant, answer):
    owner = answer.get('owner') or {}
    restaurant.owner_status = str(owner.get('status') or '')[:20]
    chosen = owner.get('password_chosen_at')
    restaurant.owner_password_chosen_at = parse_datetime(chosen) if chosen else None
    restaurant.save(update_fields=['owner_status', 'owner_password_chosen_at'])
    return owner


def refresh_owner(restaurant):
    try:
        return _keep_owner(restaurant, platform.owner_state(restaurant))
    except platform.PlatformError as exc:
        if exc.code == 'owner_not_found':
            restaurant.owner_status = ''
            restaurant.save(update_fields=['owner_status'])
            return None
        raise


def create_owner(restaurant, operator):
    answer = platform.create_owner(restaurant, str(operator))
    owner = _keep_owner(restaurant, answer)
    if answer.get('created'):
        record(operator, 'owner.created', restaurant, email=restaurant.owner_email)
    return owner


def confirm_owner(restaurant, operator):
    owner = _keep_owner(restaurant, platform.confirm_owner(restaurant, str(operator)))
    restaurant.owner_confirmed_at = timezone.now()
    restaurant.owner_confirmed_by = str(operator)
    restaurant.save(update_fields=['owner_confirmed_at', 'owner_confirmed_by'])
    record(operator, 'owner.confirmed', restaurant, email=restaurant.owner_email)
    return owner


def refuse_owner(restaurant, operator):
    owner = _keep_owner(restaurant, platform.refuse_owner(restaurant, str(operator)))
    record(operator, 'owner.refused', restaurant, email=restaurant.owner_email)
    return owner
