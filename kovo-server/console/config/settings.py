"""Settings of the console: the platform's registry of restaurants (plan §1-§2).

One codebase, two processes, chosen by KOVO_CONSOLE_PART:

- admin       The console's pages, for the platform team only. Reached through
              the private network (an SSH tunnel), with 2-factor sign-in.
- activation  The public activation service (activate.kovo-app.net). It turns
              an activation key into the restaurant's address and answers
              "where is my restaurant now?". Nothing else is mounted, and its
              database role can only touch what those two routes need.

Daily work never goes through either: devices talk to their restaurant.
"""
import os
from pathlib import Path

from django.core.exceptions import ImproperlyConfigured

BASE_DIR = Path(__file__).resolve().parent.parent

try:
    from dotenv import load_dotenv
except ImportError:
    pass
else:
    load_dotenv(BASE_DIR / '.env')


def env(name, default=None):
    value = os.environ.get(name)
    return default if value is None or value.strip() == '' else value.strip()


def env_bool(name, default=False):
    return env(name, str(default)).lower() in ('1', 'true', 'yes', 'on')


def env_int(name, default):
    try:
        return int(env(name, default))
    except ValueError:
        raise ImproperlyConfigured(f'{name} must be a whole number')


def env_list(name, default=''):
    return [item.strip() for item in env(name, default).split(',') if item.strip()]


KOVO_ENV = env('KOVO_ENV', 'development')
PRODUCTION = KOVO_ENV == 'production'
DEBUG = env_bool('DEBUG', not PRODUCTION)

KOVO_CONSOLE_PART = env('KOVO_CONSOLE_PART', 'admin')
if KOVO_CONSOLE_PART not in ('admin', 'activation'):
    raise ImproperlyConfigured('KOVO_CONSOLE_PART must be "admin" or "activation"')
ADMIN_PART = KOVO_CONSOLE_PART == 'admin'

_DEV = DEBUG and not PRODUCTION
SECRET_KEY = env('SECRET_KEY', 'dev-only-not-secret-' + 'x' * 40 if _DEV else '')
ALLOWED_HOSTS = env_list('ALLOWED_HOSTS', '' if PRODUCTION else 'localhost,127.0.0.1,[::1],testserver')

# Restaurants live at https://<slug>.<KOVO_DOMAIN>; the activation service at
# https://activate.<KOVO_DOMAIN>.
KOVO_DOMAIN = env('KOVO_DOMAIN', 'kovo-app.net')
KOVO_VERSION = env('KOVO_VERSION', 'dev')
# Version of the service agreement the owners sign (plan §13.1).
KOVO_AGREEMENT_VERSION = env('KOVO_AGREEMENT_VERSION', '1')

# Two secrets, so the public activation service never holds what lets the
# console act on a restaurant's server (registry/derived.py):
# - KOVO_ACTIVATION_SECRET (both parts): signs enrolment tokens, and hashes
#   the activation keys.
# - KOVO_CONSOLE_SECRET (admin part only): signs the console's requests to
#   each restaurant server.
KOVO_ACTIVATION_SECRET = env('KOVO_ACTIVATION_SECRET', 'dev-only-activation-secret-' + 'x' * 20 if _DEV else '')
KOVO_CONSOLE_SECRET = env('KOVO_CONSOLE_SECRET', 'dev-only-console-secret-' + 'x' * 20 if _DEV and ADMIN_PART else '')

# The restaurant servers listen on this machine; the console reaches their
# /api/platform/ routes directly, never through Caddy.
KOVO_PLATFORM_HOST = env('KOVO_PLATFORM_HOST', '127.0.0.1')
KOVO_FIRST_PORT = env_int('KOVO_FIRST_PORT', 8101)
# Only set for the commands kovoctl runs (provision, teardown): the pages and
# the activation service never hold the provisioner's password.
KOVO_PROVISION_DSN = env('KOVO_PROVISION_DSN', '')

if PRODUCTION:
    problems = []
    if DEBUG:
        problems.append('DEBUG must be off')
    if len(SECRET_KEY) < 50:
        problems.append('SECRET_KEY must be at least 50 characters')
    if not ALLOWED_HOSTS:
        problems.append('ALLOWED_HOSTS is empty')
    if not env('DB_NAME'):
        problems.append('DB_NAME is not set')
    if len(KOVO_ACTIVATION_SECRET) < 32:
        problems.append('KOVO_ACTIVATION_SECRET must be at least 32 characters')
    if ADMIN_PART and len(KOVO_CONSOLE_SECRET) < 32:
        problems.append('KOVO_CONSOLE_SECRET must be at least 32 characters')
    if not ADMIN_PART and KOVO_CONSOLE_SECRET:
        problems.append('KOVO_CONSOLE_SECRET must not be given to the activation service')
    if problems:
        raise ImproperlyConfigured('Refusing to start in production: ' + '; '.join(problems))
elif not SECRET_KEY:
    raise ImproperlyConfigured('SECRET_KEY is not set (or turn DEBUG on for local development)')

# Both parts install the same apps, so they share one set of migrations.
INSTALLED_APPS = [
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'apps.common',
    'apps.operators',
    'apps.registry',
    'apps.activation',
]

ADMIN_MIDDLEWARE = [
    'config.middleware.RequestIdMiddleware',
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
    'apps.operators.middleware.OperatorRequiredMiddleware',
]
# No sessions, no cookies of any kind: the page and its routes only see a key.
ACTIVATION_MIDDLEWARE = [
    'config.middleware.RequestIdMiddleware',
    'django.middleware.security.SecurityMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]
ROOT_URLCONF = 'config.urls_admin' if ADMIN_PART else 'config.urls_activation'
MIDDLEWARE = ADMIN_MIDDLEWARE if ADMIN_PART else ACTIVATION_MIDDLEWARE

WSGI_APPLICATION = 'config.wsgi.application'
TEMPLATES = [{
    'BACKEND': 'django.template.backends.django.DjangoTemplates',
    'DIRS': [BASE_DIR / 'templates'],
    'APP_DIRS': False,
    'OPTIONS': {
        'context_processors': [
            'django.template.context_processors.request',
            'django.contrib.messages.context_processors.messages',
        ],
    },
}]

if env('DB_NAME'):
    DATABASES = {
        'default': {
            'ENGINE': 'django.db.backends.postgresql',
            'NAME': env('DB_NAME'),
            'USER': env('DB_USER'),
            'PASSWORD': env('DB_PASSWORD'),
            'HOST': env('DB_HOST', 'localhost'),
            'PORT': env('DB_PORT', '5432'),
            'CONN_MAX_AGE': env_int('DB_CONN_MAX_AGE', 60),
            'CONN_HEALTH_CHECKS': True,
            'OPTIONS': {'options': f"-c statement_timeout={env_int('DB_STATEMENT_TIMEOUT_MS', 15000)}"},
        }
    }
else:
    # DB_SQLITE_FILE: another file, to try something without touching console.sqlite3.
    DATABASES = {
        'default': {'ENGINE': 'django.db.backends.sqlite3', 'NAME': env('DB_SQLITE_FILE', BASE_DIR / 'console.sqlite3')},
    }

DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

# Rate limits must be shared by every worker: the database cache needs no
# extra service (`manage.py createcachetable` once, at setup).
if PRODUCTION:
    CACHES = {'default': {'BACKEND': 'django.core.cache.backends.db.DatabaseCache', 'LOCATION': 'kovo_console_cache'}}
else:
    CACHES = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

AUTH_USER_MODEL = 'operators.Operator'
PASSWORD_HASHERS = ['django.contrib.auth.hashers.Argon2PasswordHasher']
AUTH_PASSWORD_VALIDATORS = [
    {'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator'},
    {'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator', 'OPTIONS': {'min_length': 12}},
    {'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator'},
    {'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator'},
]
LOGIN_URL = '/login/'

# The console's session. Through the SSH tunnel the page is plain HTTP on
# 127.0.0.1 (the tunnel itself is encrypted), and Safari drops Secure cookies
# there: turn COOKIE_SECURE on once the console is served over HTTPS.
SESSION_ENGINE = 'django.contrib.sessions.backends.db'
SESSION_COOKIE_NAME = 'kovo_console'
SESSION_COOKIE_HTTPONLY = True
SESSION_COOKIE_SAMESITE = 'Strict'
SESSION_COOKIE_SECURE = env_bool('COOKIE_SECURE', False)
SESSION_COOKIE_AGE = 8 * 3600
SESSION_EXPIRE_AT_BROWSER_CLOSE = True
# Signed out after this long without a click (operators/middleware.py).
SESSION_IDLE_SECONDS = env_int('SESSION_IDLE_MINUTES', 30) * 60
CSRF_COOKIE_HTTPONLY = True
CSRF_COOKIE_SAMESITE = 'Strict'
CSRF_COOKIE_SECURE = SESSION_COOKIE_SECURE
CSRF_TRUSTED_ORIGINS = env_list('CSRF_TRUSTED_ORIGINS', '')

# A signed agreement (PDF) is the largest thing ever sent: 10 MB.
DATA_UPLOAD_MAX_MEMORY_SIZE = 1024 * 1024
FILE_UPLOAD_MAX_MEMORY_SIZE = 10 * 1024 * 1024
AGREEMENT_MAX_BYTES = 10 * 1024 * 1024

LANGUAGE_CODE = 'en-us'
TIME_ZONE = 'UTC'
USE_I18N = False
USE_TZ = True

SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = 'same-origin'
X_FRAME_OPTIONS = 'DENY'
if PRODUCTION and not ADMIN_PART:
    # Behind Caddy, which terminates HTTPS and says so in this header.
    SECURE_PROXY_SSL_HEADER = ('HTTP_X_FORWARDED_PROTO', 'https')
# Behind Caddy, the device's address is the last X-Forwarded-For entry.
# The admin part has no proxy in front of it (the SSH tunnel).
NUM_PROXIES = env_int('NUM_PROXIES', 1 if PRODUCTION and not ADMIN_PART else 0)

SILENCED_SYSTEM_CHECKS = [
    # Caddy sends HSTS and redirects HTTP to HTTPS for the activation
    # service; the admin part is only reached through the SSH tunnel.
    'security.W004',
    'security.W008',
    # Secure cookies: see COOKIE_SECURE above. The activation part sets none.
    'security.W010',
    'security.W012',
    'security.W016',
]
if not ADMIN_PART:
    # No cookie at all, so no cross-site request to forge: its 2 routes take
    # a key or a device's secret, never a session.
    SILENCED_SYSTEM_CHECKS.append('security.W003')

TEST_RUNNER = 'config.testing.TestRunner'

LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'filters': {'request_id': {'()': 'config.logging.RequestIdFilter'}},
    'formatters': {
        'json': {'()': 'config.logging.JsonFormatter'},
        'plain': {'format': '%(levelname)s %(request_id)s %(name)s: %(message)s'},
    },
    'handlers': {
        'console': {
            'class': 'logging.StreamHandler',
            'formatter': 'json' if PRODUCTION else 'plain',
            'filters': ['request_id'],
        },
    },
    'root': {'handlers': ['console'], 'level': env('LOG_LEVEL', 'INFO')},
    'loggers': {
        'django.request': {'level': 'ERROR'},
        'django.server': {'level': 'ERROR'},
    },
}
