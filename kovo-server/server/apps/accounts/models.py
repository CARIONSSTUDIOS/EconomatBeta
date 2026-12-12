from django.contrib.auth.models import AbstractBaseUser, BaseUserManager
from django.db import models


class UserRole(models.TextChoices):
    ADMIN = 'admin', 'Admin'
    ECONOME = 'econome', 'Econome'
    COOK = 'cook', 'Cook'


class UserStatus(models.TextChoices):
    """
    pending     asked for an account from the login screen; an admin approves or rejects it
    active      can sign in
    rejected    the request was refused
    disabled    an admin turned the account off
    to_restore  has no password: its owner chooses one at the login screen (new
                account, restored account, or "ask for a new password")
    restored    the owner chose a password; an admin confirms it's really them
    deleted     removed by an admin. The row stays so the history keeps the
                name, until the restaurant's retention period anonymizes it.
    """

    PENDING = 'pending', 'Pending'
    ACTIVE = 'active', 'Active'
    REJECTED = 'rejected', 'Rejected'
    DISABLED = 'disabled', 'Disabled'
    TO_RESTORE = 'to_restore', 'To restore'
    RESTORED = 'restored', 'Restored'
    DELETED = 'deleted', 'Deleted'


class UserManager(BaseUserManager):
    def create_user(self, email, name, role, password=None, status=UserStatus.ACTIVE, permissions=None):
        if not email:
            raise ValueError('Users must have an email address')
        user = self.model(
            email=self.normalize_email(email).lower(),
            name=name,
            role=role,
            status=status,
            permissions=permissions if permissions is not None else [],
        )
        if password:
            user.set_password(password)
        else:
            user.set_unusable_password()
        user.save(using=self._db)
        return user


class User(AbstractBaseUser):
    name = models.CharField(max_length=100)
    # Stored lowercased: sign-in compares e-mails without case.
    email = models.EmailField(max_length=150, unique=True)
    role = models.CharField(max_length=20, choices=UserRole.choices)
    status = models.CharField(max_length=20, choices=UserStatus.choices, default=UserStatus.ACTIVE)
    # Rights given one by one. Empty means "the role's defaults" (permissions.py).
    permissions = models.JSONField(default=list, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    # Single session: the id of the one live session, also carried by every
    # token as its `sid` claim. Signing in elsewhere replaces it.
    active_session_id = models.UUIDField(null=True, blank=True)
    session_started_at = models.DateTimeField(null=True, blank=True)
    session_last_seen = models.DateTimeField(null=True, blank=True)
    # The enrolled device that session was opened on (apps/devices), or empty
    # (the web, or an app that sent no device credential). Revoking the device
    # ends the session.
    session_device_id = models.CharField(max_length=24, blank=True, default='')

    # Restore: this person's id in the accounts file, so a data restore links
    # movements and deliveries back to them.
    legacy_id = models.BigIntegerField(null=True, blank=True)
    password_set_at = models.DateTimeField(null=True, blank=True)

    # Latest version of the terms + privacy notice this person accepted.
    terms_version = models.CharField(max_length=40, blank=True, default='')
    terms_accepted_at = models.DateTimeField(null=True, blank=True)

    # The avatar lives in UserPhoto, loaded only when shown; lists carry just
    # this fingerprint, so a device knows when to fetch it again.
    photo_etag = models.CharField(max_length=32, blank=True, default='')

    deleted_at = models.DateTimeField(null=True, blank=True)
    anonymized = models.BooleanField(default=False)

    objects = UserManager()

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['name']

    class Meta:
        db_table = 'users'

    def __str__(self):
        return self.name

    @property
    def is_active(self):
        # Every token check reads this: only an active account gets through.
        return self.status == UserStatus.ACTIVE


class UserPhoto(models.Model):
    """The avatar, checked and cleaned of its metadata (photos.py)."""

    user = models.OneToOneField(User, on_delete=models.CASCADE, primary_key=True, related_name='photo')
    content_type = models.CharField(max_length=20)
    data = models.BinaryField()
    width = models.PositiveSmallIntegerField()
    height = models.PositiveSmallIntegerField()
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'user_photos'


class TermsAcceptance(models.Model):
    """Each acceptance of the terms + privacy notice: who, which version, when,
    from which device."""

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='terms_acceptances')
    version = models.CharField(max_length=40)
    accepted_at = models.DateTimeField(auto_now_add=True)
    device = models.CharField(max_length=120, blank=True, default='')

    class Meta:
        db_table = 'terms_acceptances'
