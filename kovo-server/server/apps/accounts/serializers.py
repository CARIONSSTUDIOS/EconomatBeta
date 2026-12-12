from django.conf import settings
from django.contrib.auth.password_validation import validate_password as validate_password_strength
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers

from .models import User, UserRole, UserStatus
from .permissions import ALL_APP_PERMISSIONS, effective_permissions


def clean_email(value):
    return value.strip().lower()


def clean_permissions(value):
    if not isinstance(value, list) or not all(isinstance(p, str) for p in value):
        raise serializers.ValidationError('Must be a list of rights')
    unknown = sorted(set(value) - set(ALL_APP_PERMISSIONS))
    if unknown:
        raise serializers.ValidationError(f'Unknown rights: {", ".join(unknown)}')
    return list(dict.fromkeys(value))


class UserSerializer(serializers.ModelSerializer):
    """What admins see of an account, and what a person sees of their own.
    Never any password, hash or photo: the photo has its own route."""

    effective_permissions = serializers.SerializerMethodField()
    has_password = serializers.SerializerMethodField()
    terms_accepted = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = [
            'id', 'name', 'email', 'role', 'status', 'permissions', 'effective_permissions',
            'has_password', 'photo_etag', 'terms_accepted', 'created_at', 'password_set_at',
        ]

    def get_effective_permissions(self, obj):
        return effective_permissions(obj)

    def get_has_password(self, obj):
        return obj.has_usable_password()

    def get_terms_accepted(self, obj):
        return obj.terms_version == settings.KOVO_TERMS_VERSION


class RegisterSerializer(serializers.Serializer):
    """An account request from the login screen. An admin approves it."""

    name = serializers.CharField(max_length=100, trim_whitespace=True)
    email = serializers.EmailField(max_length=150)
    password = serializers.CharField(write_only=True, trim_whitespace=False)
    role = serializers.ChoiceField(choices=[UserRole.ECONOME, UserRole.COOK], default=UserRole.ECONOME)

    def validate_email(self, value):
        value = clean_email(value)
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError('This e-mail already has an account', code='email_taken')
        return value

    def validate(self, attrs):
        candidate = User(name=attrs['name'], email=attrs['email'])
        try:
            validate_password_strength(attrs['password'], user=candidate)
        except DjangoValidationError as exc:
            raise serializers.ValidationError({'password': list(exc.messages)})
        return attrs

    def create(self, validated_data):
        return User.objects.create_user(
            email=validated_data['email'], name=validated_data['name'], role=validated_data['role'],
            password=validated_data['password'], status=UserStatus.PENDING,
        )


class CreateUserSerializer(serializers.ModelSerializer):
    """An admin creates an account WITHOUT a password: its owner chooses one at
    the login screen and the admin then confirms it."""

    class Meta:
        model = User
        fields = ['name', 'email', 'role', 'permissions']
        extra_kwargs = {'permissions': {'required': False}}

    def validate_email(self, value):
        value = clean_email(value)
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError('This e-mail already has an account', code='email_taken')
        return value

    def validate_permissions(self, value):
        return clean_permissions(value)

    def create(self, validated_data):
        return User.objects.create_user(
            email=validated_data['email'], name=validated_data['name'], role=validated_data['role'],
            permissions=validated_data.get('permissions', []), status=UserStatus.TO_RESTORE,
        )


class UpdateUserSerializer(serializers.ModelSerializer):
    """What an admin may change. No password: nobody sets someone else's."""

    status = serializers.ChoiceField(choices=[
        UserStatus.ACTIVE, UserStatus.REJECTED, UserStatus.DISABLED, UserStatus.TO_RESTORE,
    ])

    class Meta:
        model = User
        fields = ['name', 'email', 'role', 'status', 'permissions']

    def validate_email(self, value):
        value = clean_email(value)
        if User.objects.filter(email__iexact=value).exclude(pk=self.instance.pk).exists():
            raise serializers.ValidationError('This e-mail already has an account', code='email_taken')
        return value

    def validate_permissions(self, value):
        return clean_permissions(value)


class SelfUpdateSerializer(serializers.ModelSerializer):
    """What anyone may change on their own account: never role, status or rights."""

    class Meta:
        model = User
        fields = ['name', 'email']

    def validate_email(self, value):
        value = clean_email(value)
        if User.objects.filter(email__iexact=value).exclude(pk=self.instance.pk).exists():
            raise serializers.ValidationError('This e-mail already has an account', code='email_taken')
        return value
