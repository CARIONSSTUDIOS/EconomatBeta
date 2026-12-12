"""Catches missing `__init__.py` files before they cause odd failures.

Django silently ignores an app whose `migrations/` folder is missing or has
no `__init__.py`: `makemigrations` says "No changes detected", `migrate`
creates none of that app's tables, and the first query fails with "relation
users does not exist". A tests folder without one makes `manage.py test`
find no tests. These files are empty, so they're easy to forget when typing
the project by hand.
"""
import sys
from pathlib import Path

from django.apps import apps
from django.conf import settings
from django.core.checks import Error, register

PACKAGE_ROOTS = ('apps', 'config', 'tests')


def missing_package_files(base_dir, app_configs):
    base = Path(base_dir)
    missing = set()
    for config in app_configs:
        if config.name.startswith('apps.') and list(config.get_models()):
            missing.add(Path(config.path) / 'migrations' / '__init__.py')
    for root in PACKAGE_ROOTS:
        top = base / root
        if not top.is_dir():
            continue
        for folder in [top, *top.rglob('*')]:
            if folder.is_dir() and folder.name != '__pycache__' and any(folder.glob('*.py')):
                missing.add(folder / '__init__.py')
    return sorted(str(path.relative_to(base)) if path.is_relative_to(base) else str(path)
                  for path in missing if not path.exists())


@register()
def package_files(app_configs, **kwargs):
    # makemigrations is how the missing migrations get made: never block it.
    if sys.argv[1:2] == ['makemigrations']:
        return []
    errors = []
    for path in missing_package_files(settings.BASE_DIR, apps.get_app_configs()):
        folder = str(Path(path).parent)
        errors.append(Error(
            f'{path} is missing', id='kovo.E001',
            hint=f'Create it (an empty file): mkdir -p {folder} && touch {path} '
                 '- then run makemigrations and migrate again.',
        ))
    return errors
