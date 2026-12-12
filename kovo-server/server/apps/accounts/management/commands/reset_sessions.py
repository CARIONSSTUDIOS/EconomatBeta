from django.core.management.base import BaseCommand

from apps.accounts.models import User


# Ends every open session (or one person's), e.g. after a stolen device.
#
#   python manage.py reset_sessions            # everyone
#   python manage.py reset_sessions --email a@b.c
class Command(BaseCommand):
    help = 'End open sessions: everyone signs in again.'

    def add_arguments(self, parser):
        parser.add_argument('--email', help='Only this person (default: everyone).')

    def handle(self, *args, **options):
        users = User.objects.all()
        if options.get('email'):
            users = users.filter(email__iexact=options['email'].strip())
        count = users.update(active_session_id=None, session_started_at=None, session_last_seen=None)
        self.stdout.write(self.style.SUCCESS(f'Reset {count} session(s).'))
