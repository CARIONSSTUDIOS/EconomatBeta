import logging

from django.conf import settings
from django.test.runner import DiscoverRunner


class TestRunner(DiscoverRunner):
    """Production hashes passwords with Argon2, which is slow on purpose.
    Tests use a fast hasher so the suite runs in seconds, and keep the
    access log quiet."""

    def setup_test_environment(self, **kwargs):
        super().setup_test_environment(**kwargs)
        settings.PASSWORD_HASHERS = ['django.contrib.auth.hashers.MD5PasswordHasher']
        logging.getLogger('kovo.access').setLevel(logging.WARNING)
