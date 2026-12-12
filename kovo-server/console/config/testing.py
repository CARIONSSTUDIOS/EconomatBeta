import logging

from django.conf import settings
from django.test.runner import DiscoverRunner


class TestRunner(DiscoverRunner):
    """A fast password hasher for tests (production uses Argon2, slow on
    purpose), and a quiet access log."""

    def setup_test_environment(self, **kwargs):
        super().setup_test_environment(**kwargs)
        settings.PASSWORD_HASHERS = ['django.contrib.auth.hashers.MD5PasswordHasher']
        logging.getLogger('kovo.access').setLevel(logging.WARNING)
