from django.core.management.base import BaseCommand, CommandError
from django.db import connection
from psycopg2 import sql

# What the public activation service may do in the console's database, and
# nothing more: read restaurants and keys, count a key's uses, record
# activations and their events, and use the rate-limit cache. It can't read
# operators, sessions or agreements, and can't change a restaurant. (It also
# reads which migrations ran, as Django checks that when it starts.)
GRANTS = [
    ('django_migrations', 'SELECT'),
    ('restaurants', 'SELECT'),
    ('activation_keys', 'SELECT, UPDATE (uses, last_used_at)'),
    ('activations', 'SELECT, INSERT, UPDATE (last_located_at)'),
    # Adding a row returns its id, which PostgreSQL counts as reading it.
    ('events', 'INSERT, SELECT (id)'),
    ('kovo_console_cache', 'SELECT, INSERT, UPDATE, DELETE'),
]


# Run after each `migrate` and `createcachetable`, as the console's database
# owner (kovoctl release does it):
#   manage.py grant_activation_access --role kovo_activation
class Command(BaseCommand):
    help = "Gives the activation service's database role exactly what it needs."

    def add_arguments(self, parser):
        parser.add_argument('--role', required=True)

    def handle(self, *args, **options):
        if connection.vendor != 'postgresql':
            raise CommandError('Only for PostgreSQL')
        role = sql.Identifier(options['role'])
        with connection.cursor() as cursor:
            cursor.execute(sql.SQL('GRANT CONNECT ON DATABASE {} TO {}').format(
                sql.Identifier(connection.settings_dict['NAME']), role))
            cursor.execute(sql.SQL('GRANT USAGE ON SCHEMA public TO {}').format(role))
            for table, privileges in GRANTS:
                cursor.execute(sql.SQL('REVOKE ALL ON {} FROM {}').format(sql.Identifier(table), role))
                cursor.execute(sql.SQL(f'GRANT {privileges} ON {{}} TO {{}}').format(sql.Identifier(table), role))
        self.stdout.write(self.style.SUCCESS(f'{options["role"]}: ' + '; '.join(f'{t} {p}' for t, p in GRANTS)))
