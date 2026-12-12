from django.core.management.base import BaseCommand, CommandError

from apps.system.audit import audit
from apps.system.models import RestaurantSettings


# Run on the server by the platform team BEFORE looking at a restaurant's data,
# and again when done. It refuses unless the restaurant's admin opened support
# access (Settings, 48 hours). Each run is written to the restaurant's audit
# log, where its admins see who looked, when and why.
#
#   python manage.py support_session start --operator "Awa" --reason "Ticket 12: missing lot"
#   python manage.py support_session end --operator "Awa"
class Command(BaseCommand):
    help = 'Record the start or end of a support session (needs support access to be open).'

    def add_arguments(self, parser):
        parser.add_argument('action', choices=['start', 'end'])
        parser.add_argument('--operator', required=True, help='Who is looking.')
        parser.add_argument('--reason', default='', help='Why (required to start).')

    def handle(self, *args, **options):
        operator = options['operator'].strip()
        reason = options['reason'].strip()
        if not operator:
            raise CommandError('--operator is required.')
        settings = RestaurantSettings.load()
        if options['action'] == 'start':
            if not settings.support_access_open:
                raise CommandError('Support access is closed: the restaurant must open it in Settings first.')
            if not reason:
                raise CommandError('--reason is required to start a session.')
            audit(f'Support: {operator}', 'support.session_started', reason=reason[:200],
                  access_until=settings.support_access_until.isoformat())
            self.stdout.write(self.style.SUCCESS(
                f'Session recorded. Access closes at {settings.support_access_until:%Y-%m-%d %H:%M} UTC.'))
        else:
            audit(f'Support: {operator}', 'support.session_ended', reason=reason[:200])
            self.stdout.write(self.style.SUCCESS('End of session recorded.'))
