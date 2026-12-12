# The platform server

Every restaurant, the console and the activation service, on one server (plan §5, option B: system services, no containers). Everything that needs root goes through **kovoctl** (`bin/kovoctl`). It does what the console decides, and puts each restaurant's secrets straight into owner-only files.

| What | Runs as | Listens on | Reached through |
|---|---|---|---|
| A restaurant server (`kovo-restaurant@<slug>`) | `kovo-<slug>` | 127.0.0.1:8101, 8102… | Caddy, `https://<slug>.kovo-app.net` |
| Its jobs, nightly backup, weekly drill | timers | — | — |
| The console's pages (`kovo-console`) | `kovo-console` | 127.0.0.1:8090 | **an SSH tunnel only** |
| The activation service (`kovo-activation`) | `kovo-activation` | 127.0.0.1:8091 | Caddy, `https://activate.kovo-app.net` |
| PostgreSQL 18 | `postgres` | local socket | — |
| Caddy | `caddy` | 80, 443 | the internet |

| Path | What |
|---|---|
| `/srv/kovo/releases/<version>/` | One release: this repository at a tag, plus its `venv/` |
| `/srv/kovo/current` | A link to the release in use (a rollback switches this link) |
| `/srv/kovo/web/current/` | The web's static files, the same for every restaurant |
| `/etc/kovo/platform.env` | Shared settings (no secret) |
| `/etc/kovo/console.env`, `activation.env`, `provisioner.env` | The console's settings and secrets |
| `/etc/kovo/restaurants/<slug>.env`, `<slug>.owner.env` | One restaurant's settings and secrets, written by kovoctl |
| `/etc/kovo/backup/` | `restic-password`, and one file per off-site repository in `repos/` |
| `/etc/caddy/Caddyfile`, `/etc/caddy/kovo/<slug>.caddy` | Caddy, and one small file per restaurant written by kovoctl |
| `/var/lib/kovo/backups/<slug>/` | Last night's and the previous night's copies, before and after they go off-site |
| `/var/lib/kovo/exports/` | Final exports of closed restaurants, to hand over |

Replace `kovo-app.net` with your domain everywhere, including in `Caddyfile`.

## 1. Preparing the server (once)

### The machine
1. **Ubuntu 24.04 LTS**, e.g. on a Hetzner Cloud server (plan §12.3). Before anything else:
   - an admin user with sudo, and SSH keys only (no password, no root login);
   - a firewall that lets in only 22, 80 and 443.
2. **PostgreSQL 18**, from PostgreSQL's own repository:
   ```bash
   sudo apt install -y postgresql-common
   ```
   ```bash
   sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh
   ```
   ```bash
   sudo apt update && sudo apt install -y postgresql-18 python3-venv restic curl
   ```
3. **Caddy, with the Cloudflare DNS module** (the wildcard certificate needs it):
   1. Install Caddy from its repository (caddyserver.com/docs/install, "Debian, Ubuntu").
   2. On caddyserver.com/download, pick Linux amd64 and the `caddy-dns/cloudflare` package, then download that build to the server as `./caddy`.
   3. Keep the package's service with your build (caddyserver.com/docs/build):
      ```bash
      sudo dpkg-divert --divert /usr/bin/caddy.default --rename /usr/bin/caddy
      ```
      ```bash
      sudo mv ./caddy /usr/bin/caddy.custom && sudo chmod 0755 /usr/bin/caddy.custom
      ```
      ```bash
      sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.default 10
      ```
      ```bash
      sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.custom 50
      ```
   4. Check it: `caddy list-modules | grep dns.providers.cloudflare` must print one line.

### Users and folders
```bash
sudo groupadd --system kovo
```
```bash
for u in kovo-console kovo-activation; do sudo useradd --system --user-group --groups kovo --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin $u; done
```
```bash
sudo mkdir -p /srv/kovo/releases /srv/kovo/web /etc/kovo/restaurants /etc/kovo/backup/repos /etc/caddy/kovo /var/lib/kovo/state /var/cache/kovo-restic
```
```bash
sudo chmod 0750 /etc/kovo && sudo chgrp kovo /etc/kovo && sudo chmod 0700 /etc/kovo/backup
```

### PostgreSQL
1. Run `postgresql/setup.sql`, then give each of its 3 roles a password (psql asks for it without showing it):
   ```bash
   sudo -u postgres psql -f postgresql/setup.sql
   ```
   ```bash
   for r in kovo_provisioner kovo_console kovo_activation; do sudo -u postgres psql -c "\password $r"; done
   ```
2. In `/etc/postgresql/18/main/pg_hba.conf`, change the `local all all peer` line as in `postgresql/pg_hba.conf.example`, then:
   ```bash
   sudo systemctl reload postgresql
   ```

### Settings files
Each file in `env/` says where it goes, its owner and its mode. Fill in:
- `platform.env`: your domain, and `KOVO_ALERT_URL` (e.g. an ntfy topic with a long random name).
- `console.env` and `activation.env`: the passwords you just chose, and the secrets (made with `python3 -c "import secrets; print(secrets.token_urlsafe(64))"`). `KOVO_ACTIVATION_SECRET` is the same in both files; `KOVO_CONSOLE_SECRET` is only in `console.env`.
- `provisioner.env`: the provisioner's password.
- `caddy.env` (for Caddy), then its drop-in: `sudo systemctl edit caddy`, add the 2 lines from the file's comment.

**Never copy these files anywhere else, and never commit them.** The nightly platform backup takes them, encrypted.

### Off-site backups
1. Make the repositories' password once, and keep a copy offline. Without it, no backup can be read:
   ```bash
   sudo sh -c 'python3 -c "import secrets; print(secrets.token_urlsafe(48))" > /etc/kovo/backup/restic-password && chmod 0600 /etc/kovo/backup/restic-password'
   ```
2. One file per repository in `/etc/kovo/backup/repos/`, from `env/backup-repos/`. The plan's pick: Cloudflare R2 **and** a Storage Box at another location.
3. Create each repository once:
   ```bash
   sudo sh -c 'set -a; . /etc/kovo/backup/repos/r2.env; restic init --password-file /etc/kovo/backup/restic-password'
   ```

### The first release
The server reads the private repository with its own read-only key. Make it with `sudo ssh-keygen -t ed25519`, then add `/root/.ssh/id_ed25519.pub` on GitHub: the repository's Settings → Deploy keys, without write access.

1. The repository at a version tag, plus its packages. `console/requirements.txt` holds the server's packages and the console's own (`segno`, which the console and the activation service need to start):
   ```bash
   sudo git clone --depth 1 --branch 2026.11.0 git@github.com:<your-account>/kovo.git /srv/kovo/releases/2026.11.0
   ```
   ```bash
   sudo python3 -m venv /srv/kovo/releases/2026.11.0/venv
   ```
   ```bash
   sudo /srv/kovo/releases/2026.11.0/venv/bin/pip install --require-hashes -r /srv/kovo/releases/2026.11.0/console/requirements.txt
   ```
   ```bash
   sudo /srv/kovo/releases/2026.11.0/venv/bin/python -m compileall -q /srv/kovo/releases/2026.11.0
   ```
   ```bash
   sudo ln -sfn /srv/kovo/releases/2026.11.0 /srv/kovo/current
   ```
2. kovoctl and the systemd units:
   ```bash
   sudo install -m 0755 /srv/kovo/current/deploy/platform/bin/kovoctl /usr/local/sbin/kovoctl
   ```
   ```bash
   sudo cp /srv/kovo/current/deploy/platform/systemd/* /etc/systemd/system/ && sudo systemctl daemon-reload
   ```
   ```bash
   sudo systemd-analyze verify /etc/systemd/system/kovo-*
   ```
3. The console's tables, then its services. The release command does both: it migrates, gives the activation role its rights, and checks that both services answer.
   ```bash
   sudo systemctl enable kovo-console kovo-activation kovo-console-jobs.timer kovo-backup@platform.timer
   ```
   ```bash
   sudo kovoctl release /srv/kovo/releases/2026.11.0
   ```

### Caddy and the addresses
1. Copy `Caddyfile` to `/etc/caddy/Caddyfile` (with your domain), then:
   ```bash
   sudo caddy validate --config /etc/caddy/Caddyfile && sudo systemctl reload caddy
   ```
2. At your DNS provider, one record: `*.kovo-app.net` → the server's address (A, and AAAA if it has IPv6). It covers every restaurant and `activate.`.
3. `https://activate.kovo-app.net` must show the activation page. The first certificate can take a minute.

### The first operator
1. Make the first operator. It asks for a password, shows a setup key for the authenticator app, waits for a code from it, then shows 10 recovery codes once:
   ```bash
   sudo kovoctl console -- operator create --email you@example.com --name "Your name"
   ```
2. From your own computer, open the tunnel, then open `http://127.0.0.1:8090`:
   ```bash
   ssh -L 8090:127.0.0.1:8090 <you>@<server>
   ```

### The web
The web team's build goes to `/srv/kovo/web/current/`, readable by Caddy. Every restaurant serves the same files.

## 2. A new restaurant
1. **The owner signs the service agreement** (plan §13.1).
2. **In the console:** Register a restaurant, with the signed copy (PDF).
3. **On the server.** This command does the whole setup:
   - the database and its 2 roles;
   - the settings files and the system user;
   - the tables, the services and its address.

   ```bash
   sudo kovoctl install <slug>
   ```
4. **In the console:** Create the owner's account. Tell the owner to open `https://<slug>.kovo-app.net` and sign in with their e-mail: they're asked to choose a password.
5. **The console then shows** "Confirm: it was them". Call the owner to check it was them, then confirm.
6. **Make an activation key** for their devices.

### A restaurant moving from the web (plan §10)
Do steps 1 to 5 above first, then:
1. **On the web:** download the restaurant's backup (Settings → Backup), after closing time.
2. **On your computer**, from `kovo/`, with the restaurant's id from its console page:
   ```bash
   python tools/backup_migrator/migrate.py <web backup>.json --restaurant-id <r_…>
   ```
   **Read `<slug>-report.md`** before going on.
3. **Copy `<slug>-accounts.json` and `<slug>-data.json`** to the server, into your own home folder (`scp`).
4. **On the server, the accounts first.** Each command below runs as the preview first (`--dry-run`), then without it:
   ```bash
   sudo kovoctl manage <slug> -- restore_backup accounts - --dry-run < <slug>-accounts.json
   ```
   ```bash
   sudo kovoctl manage <slug> -- restore_backup accounts - < <slug>-accounts.json
   ```
5. **Then the data.** The preview's counts must equal the report's, with nothing skipped and no one missing:
   ```bash
   sudo kovoctl manage <slug> -- restore_backup data - --dry-run < <slug>-data.json
   ```
   ```bash
   sudo kovoctl manage <slug> -- restore_backup data - < <slug>-data.json
   ```
   It prints each product's stock and each month's purchases: they must match the report's tables.
6. **Delete the files** on the server and on your computer once the restaurant is checked: they hold its staff's names and e-mails.

## 3. Day to day
| What | Command |
|---|---|
| How everything is: services, backup age, last drill | `sudo kovoctl status` |
| Let support look at a restaurant's data (it must have opened support access) | `sudo kovoctl manage <slug> -- support_session start --operator "<you>" --reason "<why>"`, then `end` |
| Stop a restaurant, data kept | `sudo kovoctl suspend <slug> --reason "<why>"`, then `resume` |
| Its settings again from the console | `sudo kovoctl update <slug>` |
| New passwords and keys (a leak, someone left) | `sudo kovoctl rotate <slug>` |
| The contract ended: final export, then stop | `sudo kovoctl close <slug>` (hand over `/var/lib/kovo/exports/<slug>-final-…`) |
| 30 days later: delete everything, off-site copies too | `sudo kovoctl remove <slug>` |
| A backup now | `sudo systemctl start kovo-backup@<slug>` |

**Backups:** every night, each restaurant's export and database dump go encrypted to every repository. 14 daily, 8 weekly and 12 monthly copies are kept. Every week, `kovo-drill@<slug>` restores the last one from off-site into a scratch database and compares its rows. Turn both timers on with the restaurant (kovoctl does).

## 4. A new release
1. Tag it in git (e.g. `2026.11.1`), then on the server, the same 4 commands as the first release, into `/srv/kovo/releases/2026.11.1`: `git clone`, `venv`, `pip install`, `compileall`. Don't change the `current` link.
2. Then:
   ```bash
   sudo kovoctl release /srv/kovo/releases/2026.11.1
   ```
   For each restaurant it:
   1. backs up the database;
   2. runs the migrations as its owner role;
   3. switches the `current` link only once every migration has passed;
   4. restarts everything and checks it answers.

   If one server doesn't come back, everything switches back to the previous release. Migrations add, then remove a release later ("expand, then contract"), so the previous release still runs on the new tables.
3. If `deploy/platform/bin/kovoctl` changed, install the new copy (`sudo install -m 0755 …`). Do the same for the units in `systemd/`, then `sudo systemctl daemon-reload`.

## 5. When something fails
- **A failed backup, drill or job** posts a message to `KOVO_ALERT_URL`.
- **The logs:** `journalctl -u kovo-restaurant@<slug>` (or `kovo-backup@<slug>`, `kovo-console`…). They hold the address and the path of each request, never what was sent.
- **A restaurant's address answers 404:** its file in `/etc/caddy/kovo/` is missing. Run `sudo kovoctl update <slug>`.

## 6. Not here yet
- **Continuous WAL archiving** (pgBackRest), so a crash loses minutes rather than up to a day. To set up before the first restaurant pays.
- **Monitoring from outside the server:** uptime checks on `/api/health/ready` and `https://activate.<domain>/health/ready`, backup age, certificates (plan §5.7).
- **Releases built by CI**, rather than `git clone` on the server (plan §5.5).
