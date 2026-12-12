"""Turns a web backup into the two files the new restaurant server restores
(plan §4.3), with a report of everything changed on the way.

    python tools/backup_migrator/migrate.py lecarre.json --restaurant-id r_…

Writes, next to the web file (or in --out):
    lecarre-accounts.json   restored first
    lecarre-data.json       restored second
    lecarre-report.md       what changed, and what to check after the restore
"""
import argparse
import json
import re
import sys
from pathlib import Path
from zoneinfo import ZoneInfoNotFoundError

from convert import NotAWebBackup, convert


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('web_backup', help='the file downloaded from the web (Settings → Backup)')
    parser.add_argument('--restaurant-id', help="the restaurant's id on its console page (r_…). Without it, the "
                                                "restore asks to type the restaurant's name")
    parser.add_argument('--out', help="folder for the 3 files (default: the web file's folder)")
    parser.add_argument('--time-zone', default='Africa/Dakar',
                        help='for the dates the web left empty (default: Africa/Dakar)')
    args = parser.parse_args(argv)

    if args.restaurant_id and not re.fullmatch(r'r_[a-z0-9]{6,32}', args.restaurant_id):
        print(f'"{args.restaurant_id}" is not a console id: it looks like r_8k2m4q7x9w.', file=sys.stderr)
        return 2
    source = Path(args.web_backup).expanduser()
    try:
        payload = json.loads(source.read_text(encoding='utf-8'))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        print(f'Cannot read {source}: {exc}', file=sys.stderr)
        return 1
    try:
        result = convert(payload, restaurant_id=args.restaurant_id, time_zone=args.time_zone)
    except NotAWebBackup as exc:
        print(f'{source.name}: {exc}', file=sys.stderr)
        return 1
    except ZoneInfoNotFoundError:
        print(f'Unknown time zone "{args.time_zone}" (e.g. Africa/Dakar).', file=sys.stderr)
        return 2

    out = Path(args.out).expanduser() if args.out else source.parent
    out.mkdir(parents=True, exist_ok=True)
    paths = {kind: out / f'{result.slug}-{kind}.json' for kind in ('accounts', 'data')}
    for kind, file in (('accounts', result.accounts), ('data', result.data)):
        paths[kind].write_text(json.dumps(file, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    report = out / f'{result.slug}-report.md'
    report.write_text(result.report.markdown(paths), encoding='utf-8')

    for line in result.report.summary_lines():
        print(line)
    print(f'Wrote {paths["accounts"].name} and {paths["data"].name} in {out}')
    print(f'Read {report.name} before restoring: {result.report.attention()} lists to look at.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
