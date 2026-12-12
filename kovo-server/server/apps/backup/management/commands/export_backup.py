import json
import os
from pathlib import Path

from django.core.management.base import BaseCommand
from django.utils import timezone

from apps.backup.exporting import accounts_file, data_file
from apps.system.audit import audit


# The nightly backup's v2 files, written next to the database dump. The backup
# job then encrypts and copies the folder off-site (batch 2).
#
#   python manage.py export_backup --out /var/backups/kovo/lecarre
class Command(BaseCommand):
    help = 'Write the accounts and data backup files (format v2) into a folder.'

    def add_arguments(self, parser):
        parser.add_argument('--out', required=True, help='Folder to write into (created if needed).')

    def handle(self, *args, **options):
        folder = Path(options['out'])
        folder.mkdir(parents=True, exist_ok=True)
        stamp = timezone.now().strftime('%Y%m%d-%H%M%S')
        written = []
        for kind, build in (('accounts', accounts_file), ('data', data_file)):
            path = folder / f'{kind}-{stamp}.json'
            # Owner-only from the first byte: the files hold names and e-mails.
            fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
            with os.fdopen(fd, 'w', encoding='utf-8') as handle:
                json.dump(build(), handle, ensure_ascii=False)
            written.append(path.name)
        audit('export_backup command', 'backup.nightly_exported', files=written)
        self.stdout.write(self.style.SUCCESS('Wrote ' + ', '.join(written)))
