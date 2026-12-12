import json
import sys
from collections import defaultdict
from decimal import Decimal

from django.conf import settings
from django.core.management.base import BaseCommand, CommandError

from apps.articles.models import Article
from apps.articles.stock import open_lots_by_article
from apps.backup.fileformat import ACCOUNTS, DATA, check_file
from apps.backup.restoring import DataRestore, restore_accounts, stock_is_empty
from apps.batches.models import Batch
from apps.common.errors import KovoError
from apps.system.audit import audit


# Restores the two backup files from the server itself: at the move from the
# web (plan §10, step 5), with the files tools/backup_migrator made. The same
# checks as the restore routes; access to the server stands in for the
# admin's password. After a data restore it prints each product's stock and
# each month's purchases, to compare with the migration report.
#
#   python manage.py restore_backup accounts lecarre-accounts.json --dry-run
#   sudo kovoctl manage lecarre -- restore_backup data - < lecarre-data.json
class Command(BaseCommand):
    help = 'Restore a backup file (format v2): the accounts first, then the data.'

    def add_arguments(self, parser):
        parser.add_argument('kind', choices=['accounts', 'data'])
        parser.add_argument('file', help='The file, or - to read it from the input.')
        parser.add_argument('--dry-run', action='store_true', help='Show what would be restored; write nothing.')
        parser.add_argument('--confirm-name', default='',
                            help="For a file from another restaurant (or the web): that restaurant's name.")

    def handle(self, *args, kind, file, dry_run, confirm_name, **options):
        try:
            content = json.loads(sys.stdin.read() if file == '-' else open(file, encoding='utf-8').read())
        except (OSError, UnicodeDecodeError, ValueError) as exc:
            raise CommandError(f'Cannot read {file}: {exc}')
        try:
            header = check_file(content, ACCOUNTS if kind == 'accounts' else DATA, kind, confirm_name)
        except KovoError as exc:
            name = exc.extra.get('restaurant_name')
            raise CommandError(f'{exc.detail}' + (f': --confirm-name "{name}"' if name else ''))
        source = {'from_restaurant': header['restaurant_id'], 'file_date': header['created_at']}
        if kind == 'accounts':
            self.accounts(content, dry_run, source)
        else:
            self.data(content, dry_run, source, same_restaurant=header['restaurant_id'] == settings.KOVO_RESTAURANT_ID)

    def accounts(self, content, dry_run, source):
        result = restore_accounts(content, dry_run)
        if not dry_run:
            audit('restore_backup command', 'backup.accounts_restored', created=result['created'],
                  kept=result['kept'], **source)
        self.stdout.write(f'{"Would create" if dry_run else "Created"} {result["created"]} accounts, '
                          f'{result["to_restore"]} of them choosing a new password; kept {result["kept"]} '
                          f'already here; {result["invalid"]} invalid.')

    def data(self, content, dry_run, source, same_restaurant):
        empty = stock_is_empty()
        if not empty and not dry_run:
            raise CommandError('Restore only works on an empty stock: reset first')
        restore = DataRestore(content).plan()
        summary = restore.summary()
        if not dry_run:
            restore.apply(same_restaurant=same_restaurant)
            audit('restore_backup command', 'backup.data_restored', counts=summary['counts'], **source)
        self.stdout.write(('Would restore: ' if dry_run else 'Restored: ')
                          + ', '.join(f'{table} {n}' for table, n in summary['counts'].items()))
        self.stdout.write('Skipped: ' + (', '.join(f'{t} {n}' for t, n in summary['skipped'].items()) or 'nothing'))
        missing = summary['missing_people']
        if missing['count']:
            self.stdout.write(self.style.WARNING(
                f'{missing["count"]} people in the history have no account here ({", ".join(missing["names"])}): '
                'restore the accounts first'))
        if dry_run:
            if not empty:
                self.stdout.write(self.style.WARNING(
                    'The stock here is not empty: the restore itself would be refused.'))
            return
        self.stdout.write('\nStock of each product:')
        lots = open_lots_by_article()
        for article in sorted(Article.objects.all(), key=lambda a: a.name.lower()):
            self.stdout.write(f'  {article.name}: {sum(lot.quantity for lot in lots.get(article.id, []))}')
        self.stdout.write('Purchases by month:')
        months = defaultdict(Decimal)
        for lot in Batch.objects.filter(initial_quantity__gt=0):
            months[lot.received_at.strftime('%Y-%m')] += lot.initial_quantity * lot.purchase_price
        for month, amount in sorted(months.items()):
            self.stdout.write(f'  {month}: {amount:,.0f}'.replace(',', ' '))
