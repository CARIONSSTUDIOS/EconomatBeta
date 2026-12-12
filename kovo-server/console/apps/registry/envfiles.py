"""What goes into a restaurant server's settings files.

kovoctl writes them on the server, owner-only (deploy/platform/README.md):

    /etc/kovo/restaurants/<slug>.env        the service's settings and secrets
    /etc/kovo/restaurants/<slug>.owner.env  the owner role, for migrations and
                                            backups; readable by root only

What every restaurant shares (production mode, database host, versions)
comes from /etc/kovo/platform.env instead.
"""
from . import derived


def restaurant_env(restaurant, secret_key=None, app_password=None):
    """The service's settings. Without secret_key and app_password, only what
    the console can always write again (for an update): kovoctl keeps the
    secrets already in the file."""
    values = {
        'KOVO_RESTAURANT_ID': restaurant.id,
        'KOVO_RESTAURANT_SLUG': restaurant.slug,
        'KOVO_RESTAURANT_NAME': restaurant.name,
        'KOVO_TIME_ZONE': restaurant.time_zone,
        'ALLOWED_HOSTS': restaurant.host,
        'KOVO_PORT': str(restaurant.port),
        'KOVO_WORKERS': str(restaurant.workers),
        'DB_NAME': restaurant.db_name,
        'DB_USER': restaurant.db_app_role,
        'KOVO_ENROL_KEY': derived.enrol_key(restaurant),
        'KOVO_PLATFORM_KEY': derived.platform_key(restaurant),
    }
    if secret_key is not None:
        values['SECRET_KEY'] = secret_key
    if app_password is not None:
        values['DB_PASSWORD'] = app_password
    return values


def owner_env(restaurant, owner_password):
    return {'DB_USER': restaurant.db_owner_role, 'DB_PASSWORD': owner_password}
