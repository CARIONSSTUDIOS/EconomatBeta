import getpass

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.core.management.base import BaseCommand, CommandError

from apps.accounts.models import User, UserRole, UserStatus


# WHY: the first admin used to be created with `manage.py shell -c` and the
# password typed into the command itself, where it stays in the shell history.
# This asks for it without showing it and applies the password rules. It is
# also the way back in if every admin forgot their password: on an existing
# e-mail it sets a new password and makes the account an active admin again.
#
# Usage:
#   python manage.py create_admin --email admin@example.com --name "Admin"
class Command(BaseCommand):
    help = "Create an administrator, or give an existing account a new password and admin rights."

    def add_arguments(self, parser):
        parser.add_argument('--email', required=True)
        parser.add_argument('--name', default='Admin', help='Only used for a new account.')

    def handle(self, *args, **options):
        email = options['email'].strip().lower()
        user = User.objects.filter(email__iexact=email).first()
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
            User.objects.create_user(email=email, name=options['name'], role=UserRole.ADMIN, password=password)
            self.stdout.write(self.style.SUCCESS(f'Administrator {email} created.'))
            return

        user.set_password(password)
        user.role = UserRole.ADMIN
        user.status = UserStatus.ACTIVE
        user.is_active = True
        user.password_set_at = None
        # Ends any open session (single-session fields, see reset_sessions).
        user.active_session_id = None
        user.session_started_at = None
        user.session_last_seen = None
        user.save()
        self.stdout.write(self.style.SUCCESS(f'{email} is an active administrator with the new password.'))