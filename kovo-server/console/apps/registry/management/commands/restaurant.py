import json

from django.core.management.base import BaseCommand, CommandError

from apps.registry import services
from apps.registry.events import command_actor
from apps.registry.models import Restaurant, Status
from apps.registry.provisioning import ProvisioningError


# Run by kovoctl on the server, as the console's user (deploy/platform/bin/kovoctl).
# Each prints one JSON object. `provision` and `rotate` print secrets, which
# kovoctl writes straight into the restaurant's files: they refuse to print to
# a terminal.
#
#   manage.py restaurant provision <slug>
#   manage.py restaurant settings <slug>
#   manage.py restaurant rotate <slug>
#   manage.py restaurant status <slug> active|suspended|closed [--reason "..."]
#   manage.py restaurant teardown <slug> --confirm <slug> [--early]
#   manage.py restaurant list
class Command(BaseCommand):
    help = 'The registry side of kovoctl: provision, settings, rotate, status, teardown, list.'

    def add_arguments(self, parser):
        parser.add_argument('action', choices=['provision', 'settings', 'rotate', 'status', 'teardown', 'list'])
        parser.add_argument('slug', nargs='?')
        parser.add_argument('new_status', nargs='?', choices=[Status.ACTIVE, Status.SUSPENDED, Status.CLOSED])
        parser.add_argument('--reason', default='')
        parser.add_argument('--confirm', default='', help='teardown: the slug again')
        parser.add_argument('--early', action='store_true', help='teardown: before the retention period ends')

    def handle(self, *args, **options):
        action = options['action']
        if action == 'list':
            return self._print([{'id': r.id, 'slug': r.slug, 'name': r.name, 'status': r.status, 'port': r.port,
                                 'url': r.url} for r in Restaurant.objects.order_by('slug')])
        restaurant = Restaurant.objects.filter(slug=options['slug'] or '').first()
        if restaurant is None:
            raise CommandError(f'No restaurant with the address "{options["slug"]}"')
        actor = command_actor()
        if action in ('provision', 'rotate') and self.stdout.isatty():
            raise CommandError('This prints secrets: run it through kovoctl, never by hand.')
        try:
            if action == 'provision':
                return self._print(services.provision(restaurant, actor))
            if action == 'rotate':
                return self._print(services.rotate(restaurant, actor))
            if action == 'settings':
                return self._print(services.settings_update(restaurant))
            if action == 'status':
                if not options['new_status']:
                    raise CommandError('Which status? active, suspended or closed')
                services.set_status(restaurant, options['new_status'], actor, options['reason'])
                return self._print({'restaurant': {'slug': restaurant.slug, 'status': restaurant.status,
                                                   'delete_after': str(restaurant.delete_after or '')}})
            if options['confirm'] != restaurant.slug:
                raise CommandError('Type the address again with --confirm: this deletes its database for good.')
            return self._print(services.teardown(restaurant, actor, early=options['early']))
        except (services.ActionRefused, ProvisioningError) as exc:
            raise CommandError(str(exc))

    def _print(self, data):
        self.stdout.write(json.dumps(data, ensure_ascii=False))
