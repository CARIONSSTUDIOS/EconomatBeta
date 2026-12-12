"""A restaurant's own database and its 2 roles (plan §2.4-§2.5).

Run by the provisioner role: it can create databases and roles, but it is not
a superuser. On PostgreSQL 16 and newer it can only manage the roles it made.

    kovo_<slug>_owner   owns the tables; used only by migrations and backups
    kovo_<slug>_app     the server's role: reads and writes rows, can't change
                        tables, at most CONNECTION_LIMIT connections, and
                        no query longer than STATEMENT_TIMEOUT

Nobody else can connect to the database, not even another restaurant's role.
Passwords never travel in clear text: the console sends PostgreSQL their
SCRAM verifier, so they can't end up in its logs. They're never stored by
the console either: kovoctl writes them into the restaurant's files.

Only commands run by kovoctl call this module (provision, rotate, teardown):
the console's pages and the activation service never have KOVO_PROVISION_DSN.
"""
import base64
import hashlib
import hmac
import os
import secrets
from contextlib import contextmanager

from django.conf import settings

CONNECTION_LIMIT = 12
STATEMENT_TIMEOUT = '15s'
IDLE_IN_TRANSACTION_TIMEOUT = '60s'


class ProvisioningError(Exception):
    pass


def new_password():
    return secrets.token_urlsafe(32)


def new_secret_key():
    return secrets.token_urlsafe(64)


def scram_verifier(password, iterations=4096):
    """What PostgreSQL stores for a password (the same as psql's \\password)."""
    salt = os.urandom(16)
    salted = hashlib.pbkdf2_hmac('sha256', password.encode(), salt, iterations)
    client_key = hmac.new(salted, b'Client Key', hashlib.sha256).digest()
    stored_key = hashlib.sha256(client_key).digest()
    server_key = hmac.new(salted, b'Server Key', hashlib.sha256).digest()

    def b64(raw):
        return base64.b64encode(raw).decode()

    return f'SCRAM-SHA-256${iterations}:{b64(salt)}${b64(stored_key)}:{b64(server_key)}'


def names_for(slug):
    return {'db_name': f'kovo_{slug}', 'db_owner_role': f'kovo_{slug}_owner', 'db_app_role': f'kovo_{slug}_app'}


@contextmanager
def _connect(dbname='postgres'):
    """A cursor on its own connection, closed afterwards. Every statement
    stands alone (CREATE DATABASE can't run inside a transaction)."""
    import psycopg2

    if not settings.KOVO_PROVISION_DSN:
        raise ProvisioningError('KOVO_PROVISION_DSN is not set: run this through kovoctl on the server')
    connection = psycopg2.connect(settings.KOVO_PROVISION_DSN, dbname=dbname)
    try:
        connection.autocommit = True
        with connection.cursor() as cursor:
            yield cursor
    finally:
        connection.close()


def _run(cursor, statement, *identifiers, literal=None):
    from psycopg2 import sql

    args = {f'i{n}': sql.Identifier(name) for n, name in enumerate(identifiers)}
    if literal is not None:
        args['lit'] = sql.Literal(literal)
    cursor.execute(sql.SQL(statement).format(**args))


def _exists(cursor, query, value):
    cursor.execute(query, [value])
    return cursor.fetchone() is not None


def create(restaurant):
    """Creates the roles and the database. Returns the 2 new passwords."""
    db, owner, app = restaurant.db_name, restaurant.db_owner_role, restaurant.db_app_role
    passwords = {'owner': new_password(), 'app': new_password()}
    with _connect() as cur:
        for role in (owner, app):
            if _exists(cur, 'SELECT 1 FROM pg_roles WHERE rolname = %s', role):
                raise ProvisioningError(f'The role {role} already exists')
        if _exists(cur, 'SELECT 1 FROM pg_database WHERE datname = %s', db):
            raise ProvisioningError(f'The database {db} already exists')

        _run(cur, 'CREATE ROLE {i0} LOGIN PASSWORD {lit}', owner, literal=scram_verifier(passwords['owner']))
        _run(cur, f'CREATE ROLE {{i0}} LOGIN CONNECTION LIMIT {CONNECTION_LIMIT} PASSWORD {{lit}}', app,
             literal=scram_verifier(passwords['app']))
        _run(cur, f"ALTER ROLE {{i0}} SET statement_timeout = '{STATEMENT_TIMEOUT}'", app)
        _run(cur, f"ALTER ROLE {{i0}} SET idle_in_transaction_session_timeout = '{IDLE_IN_TRANSACTION_TIMEOUT}'", app)
        # To make a database owned by another role, the provisioner must be
        # able to act as that role. It doesn't inherit its rights.
        _run(cur, 'GRANT {i0} TO CURRENT_USER WITH INHERIT FALSE, SET TRUE', owner)
        _run(cur, "CREATE DATABASE {i0} OWNER {i1} ENCODING 'UTF8' TEMPLATE template0", db, owner)

    # Inside the new database, as its owner: the app role gets rows, and the
    # tables the owner creates later (migrations) follow the same rule.
    with _connect(db) as cur:
        _run(cur, 'SET ROLE {i0}', owner)
        cur.execute('REVOKE ALL ON SCHEMA public FROM PUBLIC')
        _run(cur, 'GRANT USAGE ON SCHEMA public TO {i0}', app)
        _run(cur, 'ALTER DEFAULT PRIVILEGES FOR ROLE {i0} IN SCHEMA public '
                  'GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO {i1}', owner, app)
        _run(cur, 'ALTER DEFAULT PRIVILEGES FOR ROLE {i0} IN SCHEMA public '
                  'GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO {i1}', owner, app)
        cur.execute('RESET ROLE')

    # Only the owner may change who connects; done as the owner, or
    # PostgreSQL would skip it with a mere warning. The provisioner keeps
    # CONNECT for its checks: it can act as the owner anyway.
    with _connect() as cur:
        _run(cur, 'SET ROLE {i0}', owner)
        _run(cur, 'REVOKE ALL ON DATABASE {i0} FROM PUBLIC', db)
        _run(cur, 'GRANT CONNECT, TEMPORARY ON DATABASE {i0} TO {i1}', db, app)
        _run(cur, 'GRANT CONNECT ON DATABASE {i0} TO SESSION_USER', db)
        cur.execute('RESET ROLE')
    check(restaurant)
    return passwords


def check(restaurant):
    """Refuses to go on unless the database is closed to everyone but its own
    roles, and the app role can't change tables."""
    db, owner, app = restaurant.db_name, restaurant.db_owner_role, restaurant.db_app_role
    with _connect() as cur:
        cur.execute(
            "SELECT has_database_privilege('public', %s, 'CONNECT'), "
            "has_database_privilege(%s, %s, 'CONNECT'), "
            "(SELECT rolconnlimit FROM pg_roles WHERE rolname = %s), "
            "(SELECT pg_get_userbyid(datdba) FROM pg_database WHERE datname = %s)",
            [db, app, db, app, db])
        public_connect, app_connect, limit, db_owner = cur.fetchone()
    with _connect(db) as cur:
        cur.execute("SELECT has_schema_privilege(%s, 'public', 'CREATE'), "
                    "has_schema_privilege('public', 'public', 'USAGE')", [app])
        app_create, public_usage = cur.fetchone()
    problems = []
    if public_connect:
        problems.append('everyone can connect to the database')
    if not app_connect:
        problems.append('the app role cannot connect')
    if limit != CONNECTION_LIMIT:
        problems.append('the app role has no connection limit')
    if db_owner != owner:
        problems.append('the database has the wrong owner')
    if app_create or public_usage:
        problems.append('the public schema is open')
    if problems:
        raise ProvisioningError('Database check failed: ' + '; '.join(problems))


def rotate(restaurant):
    """New passwords for both roles. Returns them."""
    passwords = {'owner': new_password(), 'app': new_password()}
    with _connect() as cur:
        _run(cur, 'ALTER ROLE {i0} PASSWORD {lit}', restaurant.db_owner_role,
             literal=scram_verifier(passwords['owner']))
        _run(cur, 'ALTER ROLE {i0} PASSWORD {lit}', restaurant.db_app_role, literal=scram_verifier(passwords['app']))
    return passwords


def drop(restaurant):
    """Removes the database and both roles, for good. Its server must be
    stopped first (no open connection)."""
    db, owner, app = restaurant.db_name, restaurant.db_owner_role, restaurant.db_app_role
    with _connect() as cur:
        if _exists(cur, 'SELECT 1 FROM pg_database WHERE datname = %s', db):
            cur.execute('SELECT count(*) FROM pg_stat_activity WHERE datname = %s', [db])
            if cur.fetchone()[0]:
                raise ProvisioningError(f'{db} still has open connections: stop its server first')
            _run(cur, 'SET ROLE {i0}', owner)
            _run(cur, 'DROP DATABASE {i0}', db)
            cur.execute('RESET ROLE')
        for role in (app, owner):
            if _exists(cur, 'SELECT 1 FROM pg_roles WHERE rolname = %s', role):
                _run(cur, 'DROP ROLE {i0}', role)
