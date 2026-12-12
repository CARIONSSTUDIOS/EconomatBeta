import getpass

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.core.management.base import BaseCommand, CommandError

from apps.accounts.models import User, UserRole, UserStatus
from apps.system.audit import audit


# The first admin of a development database, and the way back in if every
# admin forgot their password. The password is asked without being shown, so
# it never lands in the shell history. In production the console creates the
# owner's account instead (batch 2).
#
#   python manage.py create_admin --email admin@example.com --name "Admin"
class Command(BaseCommand):
    help = 'Create an administrator, or give an existing account a new password and admin rights.'

    def add_arguments(self, parser):
        parser.add_argument('--email', required=True)
        parser.add_argument('--name', default='Admin', help='Only used for a new account.')

    def handle(self, *args, **options):
        email = options['email'].strip().lower()
        user = User.objects.filter(email__iexact=email).exclude(status=UserStatus.DELETED).first()
        if user is not None:
            answer = input(f'{email} already exists. Give it a new password and make it an active administrator? [y/N] ')
            if answer.strip().lower() not in ('y', 'yes', 'o', 'oui'):
                raise CommandError('Nothing changed.')

        password = getpass.getpass('Password: ')
        if password != getpass.getpass('Password (again): '):
            raise CommandError('The two passwords are different. Nothing changed.')
        try:
            validate_password(password, user=user)
        except ValidationError as exc:
            raise CommandError(' '.join(exc.messages))

        if user is None:
            user = User.objects.create_user(email=email, name=options['name'], role=UserRole.ADMIN, password=password)
            audit('create_admin command', 'account.created', user, role=UserRole.ADMIN)
            self.stdout.write(self.style.SUCCESS(f'Administrator {email} created.'))
            return

        user.set_password(password)
        user.role = UserRole.ADMIN
        user.status = UserStatus.ACTIVE
        user.password_set_at = None
        user.active_session_id = None
        user.session_started_at = None
        user.session_last_seen = None
        user.save()
        audit('create_admin command', 'account.admin_recovered', user)
        self.stdout.write(self.style.SUCCESS(f'{email} is an active administrator with the new password.'))
