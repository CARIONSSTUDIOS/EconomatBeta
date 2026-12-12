"""Settings for one restaurant server.

Every restaurant runs its own copy of this server, with its own database and
its own SECRET_KEY. What differs between restaurants comes from the
environment: in production the console writes it when it registers the
restaurant; in development it comes from a .env file next to manage.py.
"""
import os
from datetime import timedelta
from pathlib import Path

from django.core.exceptions import ImproperlyConfigured

BASE_DIR = Path(__file__).resolve().parent.parent

# Production gets real environment variables from its service file, so
# python-dotenv is only needed on a development machine.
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


# 'production' turns on every check below. Anything else is development.
KOVO_ENV = env('KOVO_ENV', 'development')
PRODUCTION = KOVO_ENV == 'production'

DEBUG = env_bool('DEBUG', not PRODUCTION)
# A development machine works without a .env file; a server never does.
SECRET_KEY = env('SECRET_KEY', 'dev-only-not-secret-' + 'x' * 40 if DEBUG and not PRODUCTION else '')
ALLOWED_HOSTS = env_list('ALLOWED_HOSTS', '' if PRODUCTION else 'localhost,127.0.0.1,[::1],testserver')

# Who this restaurant is. Set once by the console; never edited from the app.
KOVO_RESTAURANT_ID = env('KOVO_RESTAURANT_ID', 'dev')
KOVO_RESTAURANT_SLUG = env('KOVO_RESTAURANT_SLUG', 'dev')
# Only the starting value: admins rename the restaurant in Settings.
KOVO_RESTAURANT_NAME = env('KOVO_RESTAURANT_NAME', 'Cuistock')
KOVO_TIME_ZONE = env('KOVO_TIME_ZONE', 'UTC')
KOVO_VERSION = env('KOVO_VERSION', 'dev')
# Apps older than this get "Update the app" (HTTP 426). Empty: no check.
KOVO_MIN_APP_VERSION = env('KOVO_MIN_APP_VERSION', '')
# Version of the terms of use + privacy notice everyone must have accepted.
KOVO_TERMS_VERSION = env('KOVO_TERMS_VERSION', '1')
KOVO_COOKIE_SECURE = env_bool('COOKIE_SECURE', PRODUCTION)
# Written by the console when it registers the restaurant (batch 2). Empty:
# that feature is off on this server (a development machine, the demo).
# - checks the enrolment tokens of devices activated with a key
KOVO_ENROL_KEY = env('KOVO_ENROL_KEY', '')
# - checks the console's own requests to /api/platform/
KOVO_PLATFORM_KEY = env('KOVO_PLATFORM_KEY', '')
KOVO_SHARED_DIR = BASE_DIR.parent / 'shared'

if PRODUCTION:
    problems = []
    if DEBUG:
        problems.append('DEBUG must be off')
    if len(SECRET_KEY) < 50:
        problems.append('SECRET_KEY must be at least 50 characters')
    if not ALLOWED_HOSTS:
        problems.append('ALLOWED_HOSTS is empty')
    if KOVO_RESTAURANT_ID == 'dev' or KOVO_RESTAURANT_SLUG == 'dev':
        problems.append('KOVO_RESTAURANT_ID and KOVO_RESTAURANT_SLUG must be set')
    if not env('DB_NAME'):
        problems.append('DB_NAME is not set')
    if problems:
        raise ImproperlyConfigured('Refusing to start in production: ' + '; '.join(problems))
elif not SECRET_KEY:
    raise ImproperlyConfigured('SECRET_KEY is not set (or turn DEBUG on for local development)')


INSTALLED_APPS = [
    # No django.contrib.admin, sessions or messages: the API is the only way in.
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'rest_framework',
    'apps.common',
    'apps.accounts',
    'apps.system',
    'apps.categories',
    'apps.suppliers',
    'apps.locations',
    'apps.articles',
    'apps.batches',
    'apps.movements',
    'apps.deliveries',
    'apps.alerts',
    'apps.backup',
    'apps.devices',
    'apps.platform',
]

MIDDLEWARE = [
    'config.middleware.RequestIdMiddleware',
    'django.middleware.security.SecurityMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
    'config.middleware.AppVersionMiddleware',
]

ROOT_URLCONF = 'config.urls'
WSGI_APPLICATION = 'config.wsgi.application'
TEMPLATES = []

if env('DB_NAME'):
    DATABASES = {
        'default': {
            'ENGINE': 'django.db.backends.postgresql',
            'NAME': env('DB_NAME'),
            'USER': env('DB_USER'),
            'PASSWORD': env('DB_PASSWORD'),
            'HOST': env('DB_HOST', 'localhost'),
            'PORT': env('DB_PORT', '5432'),
            # Keeps connections between requests, and checks them before use.
            'CONN_MAX_AGE': env_int('DB_CONN_MAX_AGE', 60),
            'CONN_HEALTH_CHECKS': True,
            # No single query may hold the database longer than this.
            'OPTIONS': {'options': f"-c statement_timeout={env_int('DB_STATEMENT_TIMEOUT_MS', 15000)}"},
        }
    }
else:
    # DB_SQLITE_FILE: another file, to try something without touching dev.sqlite3.
    DATABASES = {
        'default': {'ENGINE': 'django.db.backends.sqlite3', 'NAME': env('DB_SQLITE_FILE', BASE_DIR / 'dev.sqlite3')},
    }

DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

# Login limits and the settings cache must be shared by every worker process
# in production: the database cache needs no extra service
# (`manage.py createcachetable` once, at deploy).
if PRODUCTION:
    CACHES = {'default': {'BACKEND': 'django.core.cache.backends.db.DatabaseCache', 'LOCATION': 'kovo_cache'}}
else:
    CACHES = {'default': {'BACKEND': 'django.core.cache.backends.locmem.LocMemCache'}}

AUTH_USER_MODEL = 'accounts.User'
PASSWORD_HASHERS = ['django.contrib.auth.hashers.Argon2PasswordHasher']
AUTH_PASSWORD_VALIDATORS = [
    {'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator'},
    {'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator'},
    {'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator'},
    {'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator'},
]

# Server time is UTC. The restaurant's own time zone (Settings) decides what
# "today" is for every stock rule: see apps/system/clock.py.
LANGUAGE_CODE = 'en-us'
TIME_ZONE = 'UTC'
USE_I18N = False
USE_TZ = True

REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': ('apps.accounts.authentication.SessionJWTAuthentication',),
    'DEFAULT_PERMISSION_CLASSES': ('rest_framework.permissions.IsAuthenticated',),
    'DEFAULT_RENDERER_CLASSES': ('rest_framework.renderers.JSONRenderer',),
    'DEFAULT_PARSER_CLASSES': ('rest_framework.parsers.JSONParser',),
    'EXCEPTION_HANDLER': 'apps.common.errors.exception_handler',
    # Behind Caddy, the client's address is the last X-Forwarded-For entry
    # (Caddy replaces whatever the client sent), so limits count per device.
    'NUM_PROXIES': env_int('NUM_PROXIES', 1 if PRODUCTION else 0),
    'DEFAULT_THROTTLE_RATES': {
        'login': env('THROTTLE_LOGIN', '10/min'),
        'register': env('THROTTLE_REGISTER', '10/hour'),
        # Exports, restores and the reset. Wrong passwords there are limited
        # separately, to 5 a minute (accounts/reauth.py).
        'sensitive': env('THROTTLE_SENSITIVE', '30/min'),
    },
}

SIMPLE_JWT = {
    'ACCESS_TOKEN_LIFETIME': timedelta(minutes=env_int('ACCESS_TOKEN_MINUTES', 30)),
    'REFRESH_TOKEN_LIFETIME': timedelta(days=env_int('REFRESH_TOKEN_DAYS', 7)),
    'UPDATE_LAST_LOGIN': False,
    # A token says which restaurant issued it.
    'ISSUER': f'kovo:{KOVO_RESTAURANT_ID}',
}

# A session nobody has used for this long ends by itself.
SESSION_IDLE_TIMEOUT = timedelta(minutes=env_int('SESSION_IDLE_MINUTES', 15))

# The restore routes carry a whole backup file in one request.
DATA_UPLOAD_MAX_MEMORY_SIZE = env_int('MAX_UPLOAD_MB', 20) * 1024 * 1024

SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = 'same-origin'
X_FRAME_OPTIONS = 'DENY'
if PRODUCTION:
    # Caddy terminates HTTPS and says so in this header.
    SECURE_PROXY_SSL_HEADER = ('HTTP_X_FORWARDED_PROTO', 'https')

SILENCED_SYSTEM_CHECKS = [
    # Django's CSRF middleware doesn't apply to the API's views. The web's
    # cookie is SameSite=Strict and every write must carry X-Kovo-Request
    # (accounts/authentication.py); the app sends its token in a header.
    'security.W003',
    # Caddy sends HSTS and redirects HTTP to HTTPS (plan §5.2).
    'security.W004',
    'security.W008',
]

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
        # The access log already has every request; keep Django's own for errors.
        'django.request': {'level': 'ERROR'},
        'django.server': {'level': 'ERROR'},
    },
}
