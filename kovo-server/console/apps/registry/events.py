import getpass
import os

from .models import Event


def record(actor, action, restaurant=None, **details):
    """Appends one line to the console's audit log. `details` never holds a
    key, a password or a token."""
    return Event.objects.create(actor=str(actor)[:100], action=action, restaurant=restaurant, details=details)


def command_actor():
    """Who ran a command on the server. kovoctl passes the name of the person
    who ran it with sudo, so the log says who, not just "root"."""
    who = os.environ.get('KOVO_ACTOR') or os.environ.get('SUDO_USER') or getpass.getuser()
    return f'server: {who}'
