import getpass

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.core.management.base import BaseCommand, CommandError
from django.db import transaction

from apps.operators import totp
from apps.operators.models import Operator
from apps.registry.events import command_actor, record


# The platform team's accounts. There's no sign-up page: operators are made
# here, on the server, by someone who can already run commands there.
#
#   sudo kovoctl console operator create --email awa@example.com --name "Awa"
#   sudo kovoctl console operator password --email awa@example.com
#   sudo kovoctl console operator reset-2fa --email awa@example.com
#   sudo kovoctl console operator disable --email awa@example.com
#   sudo kovoctl console operator list
class Command(BaseCommand):
    help = 'Create operators, change their password or authenticator, disable them.'

    def add_arguments(self, parser):
        parser.add_argument('action', choices=['create', 'password', 'reset-2fa', 'disable', 'enable', 'list'])
        parser.add_argument('--email', default='')
        parser.add_argument('--name', default='')

    def handle(self, *args, **options):
        action = options['action']
        if action == 'list':
            for op in Operator.objects.order_by('email'):
                state = 'active' if op.is_active else 'disabled'
                self.stdout.write(f'{op.email}\t{op.name}\t{state}\tlast sign-in: {op.last_login or "never"}')
            return
        email = options['email'].strip().lower()
        if not email:
            raise CommandError('--email is required')
        if action == 'create':
            return self._create(email, options['name'].strip())
        operator = Operator.objects.filter(email__iexact=email).first()
        if operator is None:
            raise CommandError(f'No operator {email}')
        if action == 'password':
            operator.set_password(self._ask_password(operator))
            operator.save(update_fields=['password'])  # ends their open sessions
            record(command_actor(), 'operator.password_changed', email=email)
        elif action == 'reset-2fa':
            self._setup_authenticator(operator, totp.new_secret())
            record(command_actor(), 'operator.authenticator_replaced', email=email)
        else:
            operator.is_active = action == 'enable'
            operator.save(update_fields=['is_active'])
            record(command_actor(), f'operator.{action}d', email=email)
        self.stdout.write(self.style.SUCCESS('Done.'))

    def _create(self, email, name):
        if not name:
            raise CommandError('--name is required')
        if Operator.objects.filter(email__iexact=email).exists():
            raise CommandError(f'{email} already exists')
        password = self._ask_password(Operator(email=email, name=name))
        with transaction.atomic():
            operator = Operator.objects.create_operator(email, name, password)
            self._setup_authenticator(operator, operator.totp_secret)
            record(command_actor(), 'operator.created', email=email, name=name)
        self.stdout.write(self.style.SUCCESS(f'{email} can now sign in to the console.'))

    def _ask_password(self, operator):
        password = getpass.getpass('Password (12 characters or more): ')
        if password != getpass.getpass('Password (again): '):
            raise CommandError('The two passwords are different. Nothing changed.')
        try:
            validate_password(password, user=operator)
        except ValidationError as exc:
            raise CommandError(' '.join(exc.messages))
        return password

    def _setup_authenticator(self, operator, secret):
        """Shows the secret, then asks for a code from the app: a mistyped
        secret is caught now, not at the next sign-in."""
        self.stdout.write('\nIn your authenticator app, add an account with this setup key:\n')
        self.stdout.write(f'    {totp.grouped(secret)}\n')
        self.stdout.write(f'(or make a QR code of: {totp.setup_link(secret, operator.email)})\n')
        for _ in range(3):
            code = input('The 6-digit code the app shows now: ')
            if totp.matching_step(secret, code) is not None:
                break
            self.stdout.write(self.style.ERROR('That code does not match. Check the key and the phone\'s clock.'))
        else:
            raise CommandError('No matching code. Nothing changed.')
        operator.totp_secret = secret
        operator.totp_last_step = 0
        operator.save(update_fields=['totp_secret', 'totp_last_step'])
        codes = operator.new_recovery_codes()
        self.stdout.write('\nRecovery codes, each usable once if the phone is lost. Keep them offline:\n')
        for code in codes:
            self.stdout.write(f'    {code}')
        self.stdout.write('')
