from django.db import models


class Device(models.Model):
    """A tablet or computer enrolled with an activation key (plan §2.3).

    The device's credential is made here at enrolment and kept by the device
    in its Keychain or Keystore: only its SHA-256 is stored. An admin revokes
    a lost tablet in one tap, which signs out whoever is signed in on it.
    Not part of backups: a restored restaurant's tablets enrol again.
    """

    id = models.CharField(primary_key=True, max_length=24)
    # The console's record of the activation; one enrolment per activation.
    activation_id = models.CharField(max_length=24, unique=True)
    name = models.CharField(max_length=60)
    platform = models.CharField(max_length=20)
    app_version = models.CharField(max_length=20, blank=True, default='')
    secret_hash = models.CharField(max_length=64)
    enrolled_at = models.DateTimeField(auto_now_add=True)
    last_seen_at = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)
    revoked_by_name = models.CharField(max_length=100, blank=True, default='')

    class Meta:
        db_table = 'devices'
        ordering = ['-enrolled_at']

    def __str__(self):
        return self.name
