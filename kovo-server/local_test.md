# Testing the whole Kovo system on your Mac, in Docker

This guide turns a Docker container on your Mac into a small copy of the real platform server, then connects the app to it. You do on it exactly what you'll do on the real Ubuntu server (deploy/platform/README.md), with every command written out in full. Nothing assumes a command of ours is already installed: every Kovo command is given with its full path.

**At the end you have:**
- the console (register restaurants, owners, activation keys) in your browser;
- the activation service, and one or more restaurant servers, running as on the real server: PostgreSQL 18, gunicorn, systemd, Caddy, kovoctl;
- the app on the simulator (or the macOS app, or the Android emulator), activated with a key from your console, signed in as the restaurant's owner;
- if you want: a restaurant moving from the web with made-up data, nightly backups and their restore drill, suspending and resuming a restaurant, and installing a new release.

**Time:** about 45 minutes the first time. Most of it is downloads.

**You need:**
- Docker Desktop, running (the whale icon in the menu bar). Docker gives it 8 GB of memory and that's plenty.
- About 2 GB of free disk space, and internet access (the container downloads its packages).
- An authenticator app on your phone (Google Authenticator, Microsoft Authenticator, 1Password...), or the small command given in step 8 instead.
- Any PDF file (it stands in for the signed service agreement).
- For the app: Flutter (`~/flutter/bin/flutter`) and Xcode, as you already use them.

**Where each command runs.** Two places, and each block says which:
- **[Mac]**: the Terminal app on your Mac.
- **[Server]**: the shell inside the test server. Its prompt looks like `admin@kovo-test:~$`. You open it in step 1.6.

**The names used below.** The test server's container is `kovo-test`. The restaurant is `restauranttest`: you may choose another address in the console, then you type it **once** in the server's shell (step 10.1) and every server command uses it. The release (this folder's version) is `2026.11.0`. The test domain is `kovo.test`, a name reserved for tests that never reaches the internet.

---

## 1. On your Mac: the test server

### 1.1 Check that Docker runs
**[Mac]**
```bash
docker version
```
It prints a `Client` part **and** a `Server` part. Without the `Server` part, start Docker Desktop and wait until its whale icon stops moving.

### 1.2 Zip the server folder
If you received `kovo-server.zip` already, skip this step. Otherwise:

**[Mac]**
```bash
cd ~/Documents/FlutterProjects/economat_dupeForClaude
```
```bash
zip -r -X ~/Desktop/kovo-server.zip kovo-server -x '*.DS_Store'
```
This makes `kovo-server.zip` on your Desktop. A zip made with Finder's "Compress" works too: it adds a `__MACOSX` folder, which you can ignore.

### 1.3 Build the test server's image
The image is a blank Ubuntu 24.04 server with systemd, like a freshly rented server. Its recipe is `deploy/docker-test/Dockerfile` in this folder.

**[Mac]**
```bash
docker build -t kovo-test-machine ~/Documents/FlutterProjects/economat_dupeForClaude/kovo-server/deploy/docker-test
```
It ends with `naming to docker.io/library/kovo-test-machine`. If you only have the zip, unzip it anywhere and give `docker build` that folder's `deploy/docker-test` instead.

### 1.4 Start the test server
**[Mac]**
```bash
docker run -d --name kovo-test --hostname kovo-test --privileged \
  -p 127.0.0.1:8090:18090 -p 127.0.0.1:8091:18091 \
  -p 127.0.0.1:8101:18101 -p 127.0.0.1:8102:18102 -p 127.0.0.1:8103:18103 \
  kovo-test-machine
```
What this does:
- `--privileged` lets systemd run inside the container, as it does on a real server. It only reaches Docker's own Linux machine, never your Mac's files. Use it for this test server only.
- Each `-p` opens a "door" from your Mac into the container. Only your Mac can use them (`127.0.0.1`):

| On your Mac | What answers |
|---|---|
| `http://127.0.0.1:8090` | The console's pages (on the real server: through an SSH tunnel only) |
| `http://127.0.0.1:8091` | The activation service (on the real server: `https://activate.<your domain>`) |
| `http://127.0.0.1:8101`, `8102`, `8103` | The 1st, 2nd and 3rd restaurant you install (on the real server: `https://<restaurant>.<your domain>`) |

Check that it started (wait 5 seconds first):

**[Mac]**
```bash
docker exec kovo-test systemctl is-system-running
```
It prints `running`. (`starting`: wait a few seconds and try again.)

### 1.5 Put the zip inside
**[Mac]**
```bash
docker cp ~/Desktop/kovo-server.zip kovo-test:/tmp/kovo-server.zip
```

### 1.6 Open a shell in the test server
**[Mac]**
```bash
docker exec -it -u admin -w /home/admin kovo-test bash
```
The prompt becomes `admin@kovo-test:~$`. Every **[Server]** command below is typed here. `exit` leaves it; this same command opens it again. You can open several at once, in several Terminal windows.

You are `admin`, a normal user with `sudo`, as on a real server. In this test server, `sudo` never asks for a password.

---

## 2. The system packages
### 2.1 PostgreSQL 18, Python's virtual environments, restic
PostgreSQL comes from PostgreSQL's own repository (the real server does the same, plan §5.4).

**[Server]**
```bash
sudo apt-get update
sudo apt-get install -y postgresql-common
sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
sudo apt-get install -y postgresql-18 python3-venv restic
```

### 2.2 Caddy
From Caddy's own repository (caddyserver.com/docs/install, "Debian, Ubuntu"). The real server needs a special build with the Cloudflare module, for its wildcard certificate. This test server uses plain HTTP and needs no certificate, so the normal build is enough.

**[Server]**
```bash
sudo apt-get install -y debian-keyring debian-archive-keyring apt-transport-https
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list > /dev/null
sudo chmod o+r /usr/share/keyrings/caddy-stable-archive-keyring.gpg /etc/apt/sources.list.d/caddy-stable.list
sudo apt-get update
sudo apt-get install -y caddy
```

### 2.3 Check
**[Server]**
```bash
psql --version; python3 --version; caddy version; restic version
systemctl is-active postgresql caddy
```
Expected: PostgreSQL 18.x, Python 3.12.x, Caddy v2.x, restic 0.16 or newer, then `active` twice.

---

## 3. Users and folders
The same commands as the runbook (deploy/platform/README.md, "Users and folders"), plus the web's folder.

**[Server]**
```bash
sudo groupadd --system kovo
for u in kovo-console kovo-activation; do sudo useradd --system --user-group --groups kovo --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin $u; done
sudo mkdir -p /srv/kovo/releases /srv/kovo/web/current /etc/kovo/restaurants /etc/kovo/backup/repos /etc/caddy/kovo /var/lib/kovo/state /var/cache/kovo-restic
sudo chmod 0750 /etc/kovo && sudo chgrp kovo /etc/kovo && sudo chmod 0700 /etc/kovo/backup
```

---

## 4. The release (this folder)
On the real server, a release comes from `git clone` of a version tag. Here it comes from your zip. A release lives in `/srv/kovo/releases/<version>/`, with its own Python packages in `venv/`.

**[Server]**
```bash
cd /tmp
unzip -q kovo-server.zip
sudo mv /tmp/kovo-server /srv/kovo/releases/2026.11.0
sudo chown -R root:root /srv/kovo/releases/2026.11.0
sudo python3 -m venv /srv/kovo/releases/2026.11.0/venv
sudo /srv/kovo/releases/2026.11.0/venv/bin/pip install --require-hashes -r /srv/kovo/releases/2026.11.0/console/requirements.txt
sudo /srv/kovo/releases/2026.11.0/venv/bin/python -m compileall -q /srv/kovo/releases/2026.11.0
sudo ln -sfn /srv/kovo/releases/2026.11.0 /srv/kovo/current
```
**Use `console/requirements.txt`, as here** (the runbook does the same). It installs the server's packages **and** `segno`, which the console and the activation service need to start: with `server/requirements.txt` alone, `kovoctl release` stops with `No module named 'segno'`.

`pip` ends with `Successfully installed ... Django-6.0.10 ... gunicorn-26.2.0 ... segno-1.6.6`. With `--require-hashes`, pip refuses any package whose fingerprint isn't the one in the file.

---

## 5. PostgreSQL and the settings files
One block, in **one** shell: its first lines make passwords and secrets that the rest uses. If the shell closes halfway, run the whole block again.

What it does:
1. creates the 3 platform roles and the console's database (`deploy/platform/postgresql/setup.sql`);
2. gives each role a random password;
3. makes PostgreSQL ask Kovo's roles for their password (`pg_hba.conf`, as in `postgresql/pg_hba.conf.example`);
4. writes the 4 settings files of `/etc/kovo/`, each with its owner and mode (`deploy/platform/env/*.example` say which).

**[Server]**
```bash
cd /tmp
sudo -u postgres psql -f /srv/kovo/current/deploy/platform/postgresql/setup.sql

DB_PROVISIONER=$(python3 -c "import secrets; print(secrets.token_urlsafe(24))")
DB_CONSOLE=$(python3 -c "import secrets; print(secrets.token_urlsafe(24))")
DB_ACTIVATION=$(python3 -c "import secrets; print(secrets.token_urlsafe(24))")
ACTIVATION_SECRET=$(python3 -c "import secrets; print(secrets.token_urlsafe(64))")
CONSOLE_SECRET=$(python3 -c "import secrets; print(secrets.token_urlsafe(64))")

sudo -u postgres psql -c "ALTER ROLE kovo_provisioner PASSWORD '$DB_PROVISIONER'"
sudo -u postgres psql -c "ALTER ROLE kovo_console PASSWORD '$DB_CONSOLE'"
sudo -u postgres psql -c "ALTER ROLE kovo_activation PASSWORD '$DB_ACTIVATION'"
sudo sed -i -E 's/^local([[:space:]]+)all([[:space:]]+)all([[:space:]]+)peer$/local\1all\2all\3scram-sha-256/' /etc/postgresql/18/main/pg_hba.conf
sudo systemctl reload postgresql

sudo install -m 0640 -g kovo /dev/null /etc/kovo/platform.env
sudo tee /etc/kovo/platform.env > /dev/null <<EOF
KOVO_ENV=production
DEBUG=False
KOVO_DOMAIN=kovo.test
KOVO_VERSION=
KOVO_TERMS_VERSION=1
KOVO_MIN_APP_VERSION=
DB_HOST=/var/run/postgresql
DB_PORT=5432
NUM_PROXIES=1
KOVO_ALERT_URL=
EOF

sudo install -m 0640 -g kovo-console /dev/null /etc/kovo/console.env
sudo tee /etc/kovo/console.env > /dev/null <<EOF
SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_urlsafe(64))")
ALLOWED_HOSTS=127.0.0.1,localhost
DB_NAME=kovo_console
DB_USER=kovo_console
DB_PASSWORD=$DB_CONSOLE
KOVO_ACTIVATION_SECRET=$ACTIVATION_SECRET
KOVO_CONSOLE_SECRET=$CONSOLE_SECRET
ACTIVATION_DB_ROLE=kovo_activation
KOVO_AGREEMENT_VERSION=1
COOKIE_SECURE=False
EOF

sudo install -m 0640 -g kovo-activation /dev/null /etc/kovo/activation.env
sudo tee /etc/kovo/activation.env > /dev/null <<EOF
SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_urlsafe(64))")
ALLOWED_HOSTS=activate.kovo.test,127.0.0.1,localhost
DB_NAME=kovo_console
DB_USER=kovo_activation
DB_PASSWORD=$DB_ACTIVATION
KOVO_ACTIVATION_SECRET=$ACTIVATION_SECRET
EOF

sudo install -m 0600 /dev/null /etc/kovo/provisioner.env
sudo tee /etc/kovo/provisioner.env > /dev/null <<EOF
KOVO_PROVISION_DSN=host=/var/run/postgresql dbname=postgres user=kovo_provisioner password=$DB_PROVISIONER
EOF
```
`setup.sql` prints `CREATE ROLE`, `CREATE DATABASE`, `GRANT`... then each password change prints `ALTER ROLE`.

**Check** that the console's role signs in with its password, then look at the files:

**[Server]**
```bash
PGPASSWORD=$DB_CONSOLE psql -h /var/run/postgresql -U kovo_console -d kovo_console -c "select current_user"
sudo ls -l /etc/kovo
```
The first prints `kovo_console`. The list shows `activation.env`, `console.env`, `platform.env`, `provisioner.env` with owners `root kovo-activation`, `root kovo-console`, `root kovo`, `root root`.

**Differences from the real server, on purpose:**
- `KOVO_DOMAIN=kovo.test` instead of your real domain.
- The activation service also accepts `127.0.0.1` and `localhost`: that's how your Mac reaches it here.
- No `KOVO_ALERT_URL`: failures are only in the logs.
- The runbook gives the passwords with `\password`, by hand. Here they are random and you never need them: they're in the files.

---

## 6. kovoctl, the services, the first release
**[Server]**
```bash
sudo install -m 0755 /srv/kovo/current/deploy/platform/bin/kovoctl /usr/local/sbin/kovoctl
sudo cp /srv/kovo/current/deploy/platform/systemd/* /etc/systemd/system/ && sudo systemctl daemon-reload
sudo systemd-analyze verify /etc/systemd/system/kovo-*
sudo systemctl enable kovo-console kovo-activation kovo-console-jobs.timer kovo-backup@platform.timer
sudo /usr/local/sbin/kovoctl release /srv/kovo/releases/2026.11.0
```
- `systemd-analyze verify` prints nothing when every unit is right.
- `kovoctl release` creates the console's tables, gives the activation service's role its rights, starts both and checks they answer. It ends with **`Release 2026.11.0 is live.`**

From now on, kovoctl is at `/usr/local/sbin/kovoctl`. Always type that full path with `sudo` (the runbook's short `sudo kovoctl` works too, but you don't have to rely on it).

---

## 7. Caddy, and the doors to your Mac
The test server's Caddyfile (`deploy/docker-test/Caddyfile`) is the real one without HTTPS, with the doors of step 1.4 added.

**[Server]**
```bash
sudo cp /srv/kovo/current/deploy/docker-test/Caddyfile /etc/caddy/Caddyfile
sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
sudo systemctl reload caddy
```
`validate` ends with `Valid configuration`.

**Check from your Mac:**

**[Mac]**
```bash
curl http://127.0.0.1:8091/health/ready
```
It prints `{"status": "ok"}`. Then open **http://127.0.0.1:8090** in Safari or Chrome: the console's sign-in page.

---

## 8. The first operator (you, in the console)
The console has no sign-up page: its first operator is made on the server. The command asks for a password, shows a setup key for the authenticator app, waits for a 6-digit code from it, then shows 10 recovery codes once.

**[Server]**
```bash
sudo /usr/local/sbin/kovoctl console -- operator create --email you@example.com --name "Your name"
```
1. **Password:** 12 characters or more, not a common one, not close to your e-mail. Typed twice; nothing shows while you type.
2. **Setup key:** 8 groups of 4 letters and digits. In your authenticator app: add an account, "enter a setup key", type it. The app shows a 6-digit code that changes every 30 seconds.
3. **The code:** type the code the app shows **now**.
4. **Recovery codes:** for a test server, you can ignore them.

**No authenticator app?** In a second Terminal window on your Mac, this prints the current code for a setup key (paste yours between the quotes, spaces or not):

**[Mac]**
```bash
python3 -c 'import base64,hashlib,hmac,struct,sys,time; s=sys.argv[1].replace(" ",""); k=base64.b32decode(s+"="*(-len(s)%8)); d=hmac.new(k,struct.pack(">Q",int(time.time())//30),hashlib.sha1).digest(); o=d[-1]&15; print("%06d"%((struct.unpack(">I",d[o:o+4])[0]&0x7fffffff)%1000000))' 'ABCD EFGH IJKL MNOP QRST UVWX YZ23 4567'
```
Keep the setup key somewhere for the test: every sign-in to the console asks for a code. Each code works only once: for a second sign-in within 30 seconds, wait for the next code.

---

## 9. Sign in to the console
Open **http://127.0.0.1:8090**: your e-mail and password, then the 6-digit code. You land on **Restaurants**.

---

## 10. A new restaurant
### 10.1 Register it (console)
**Register a restaurant**, then fill in:

| Field | For this test |
|---|---|
| Name | `Restaurant Test` |
| Address | `restauranttest` (2 to 20 lowercase letters and digits, can't change later) |
| Time zone | `Africa/Dakar` |
| Owner's name, Owner's e-mail | `Awa Diop`, `owner@restauranttest.test` |
| Agreement version, Signed by, Signed on | `1`, `Awa Diop`, today |
| Signed copy | any PDF on your Mac (at most 10 MB) |

Then **Register**. The restaurant's page says **Registered**, and "On the server: `sudo kovoctl install restauranttest`".

**Your restaurant's address, once.** The server commands below don't contain the address: they use `$R`. In the server's shell, set it to the **Address** you typed in the console (here `restauranttest`; if you chose another one, type yours):

**[Server]**
```bash
R=restauranttest
```
`R` lives in this shell only: in a new shell, set it again before the commands of steps 10, 13 and 14.

### 10.2 Install it (server)
**[Server]**
```bash
sudo /usr/local/sbin/kovoctl install $R
```
It creates the restaurant's database and its 2 roles, its settings files (`/etc/kovo/restaurants/`), its system user, its tables, its service and timers, and its Caddy file, then checks it answers. It ends with:
```
restauranttest is online at https://restauranttest.kovo.test.
Next, in the console: create the owner's account.
```
That `https://` address is the one a real server would have. **It doesn't exist on your Mac:** the next step is required, or the app can't reach the restaurant.

### 10.3 Give it its door's address (required on this test server)
The console gives the app each restaurant's address. On a real server it's `https://<restaurant>.<domain>`; here it must be the restaurant's door on your Mac, `http://127.0.0.1:` and the port the restaurant got (8101 for the first one, 8102 for the second, 8103 for the third). The first command finds the port by itself and records the address in the console; the second sends the restaurant its new settings and restarts it:

**[Server]**
```bash
sudo /usr/local/sbin/kovoctl console -- shell -c "from apps.registry.models import Restaurant; r = Restaurant.objects.get(slug='$R'); r.url = f'http://127.0.0.1:{r.port}'; r.save(update_fields=['url']); print('Address:', r.url)"
sudo /usr/local/sbin/kovoctl update $R
```
- The first prints `16 objects imported automatically` (Django's shell always says that), then **`Address: http://127.0.0.1:8101`**. If it ends with `Restaurant.DoesNotExist` instead, `R` doesn't hold the address you registered: set it again (10.1) and run both lines again.
- The second prints `restauranttest: settings written, server restarted.`

**Check from your Mac,** a few seconds later (the restaurant restarts), with the port of the `Address:` line:

**[Mac]**
```bash
curl http://127.0.0.1:8101/api/system/settings/public/
```
It prints the restaurant's public settings: `"name":"Restaurant Test"`, `"currency":{"code":"XOF",...}`, `"server_version":"2026.11.0"`. `400 Bad Request` means the address step didn't apply: run 10.3 again.

### 10.4 Owner and activation key (console)
Reload the restaurant's page in the console. It must show **Active** and **`http://127.0.0.1:8101`**. If it still shows `https://restauranttest.kovo.test`, go back to 10.3: the app can't reach that address, and every try to activate would use up one of the key's devices.
1. **Check now**: "The server answered." The console reached the restaurant through its signed platform routes.
2. **Create the owner's account**: "Waiting for Awa Diop to choose a password: they sign in at http://127.0.0.1:8101...". That address is where the **web** will be, and the new web isn't built yet (`web_team.md`): opening it shows no page. **The owner signs in in the app instead**, at step 11.2.
3. **Activation keys**: a label (`Kitchen`), Valid for `30` days, Devices at most `5`, then **Make a key**. The key (`KOVO-XXXX-XXXX-XXXX-XXXX-XXXX`) and its QR code show **once**: keep that page open, or copy the key.

---

## 11. The app
### 11.1 Start it against the test server
The app finds its restaurant through the activation service. In development you tell it where that service is: `KOVO_ACTIVATION_URL`.

**[Mac]**
```bash
cd ~/Documents/FlutterProjects/economat_dupeForClaude
```
```bash
~/flutter/bin/flutter devices
```
Pick a device from that list, then run the app on it. The macOS app, for example:

**[Mac]**
```bash
~/flutter/bin/flutter run -d macos --dart-define=KOVO_ACTIVATION_URL=http://127.0.0.1:8091
```
- **iPhone or iPad simulator:** open the Simulator app first, then use the simulator's id from `flutter devices` instead of `macos`.
- **Android emulator:** start it first, then open its doors (the emulator's own `127.0.0.1` is the emulator, not your Mac). Use the emulator's id from `flutter devices` (for example `emulator-5554`) in place of `macos`:
  ```bash
  for p in 8091 8101 8102 8103; do ~/Library/Android/sdk/platform-tools/adb reverse tcp:$p tcp:$p; done
  ```
  Do it again after each restart of the emulator.

### 11.2 Activate, then the owner's first sign-in
The app follows the device's language (French or English); the `EN` / `FR` button at the top switches it. The names below are the English ones.

1. **Terms:** scroll to the end, then Accept.
2. **"Connect this device to your restaurant":** type the key from the console (dashes and case don't matter; the field already shows `KOVO-`), then **Activate**. Or **From a picture**: a screenshot of the console's QR code works too (on a simulator, drag the image onto it first: it goes into Photos). The app registers the device with the restaurant, and the console's page lists it under **Devices**.
3. **Sign in** with `owner@restauranttest.test` and any password: the account has none yet. The app answers with **"Account restored"**: choose the owner's password there, then **Save the password**. The app says an administrator must confirm it.
4. **In the console**, on the restaurant's page: **Check again**, then **Confirm: it was them**. (On a real platform, you call the owner first to check it was them.)
5. **In the app**, sign in with the new password: the owner is the restaurant's administrator.

From here, everything in the app talks to the test server: Delivery, Stock, Scan, Inventory, History, Settings, Accounts (create the staff's accounts there), Settings → Devices (the device you just activated).

**More devices or restaurants:** each device needs the key once (until its "Devices at most" is used up). One device can hold several restaurants: the app's restaurant menu has "Connect another restaurant".

---

## 12. Optional: a restaurant moving from the web, with made-up data
This rehearses plan §10 with `samples/web_lecarre.json`: a backup made by today's web, with ten weeks of made-up activity (names, e-mails and amounts are all invented).

1. **Console:** register a second restaurant, as in 10.1: name `Le Carré (test)`, address `lecarretest`, owner `owner@lecarretest.test`.
2. **Install it, then its door** (the second restaurant gets port 8102):

   This second restaurant's address goes in `R2` (so `R` keeps the first one):

   **[Server]**
   ```bash
   R2=lecarretest
   sudo /usr/local/sbin/kovoctl install $R2
   sudo /usr/local/sbin/kovoctl console -- shell -c "from apps.registry.models import Restaurant; r = Restaurant.objects.get(slug='$R2'); r.url = f'http://127.0.0.1:{r.port}'; r.save(update_fields=['url']); print('Address:', r.url)"
   sudo /usr/local/sbin/kovoctl update $R2
   ```
   The `Address:` line shows `http://127.0.0.1:8102`.
3. **Convert the web backup** with the migrator. It needs the new restaurant's id (`r_...`, also on its console page): the first line reads it from the console, the second shows it:

   **[Server]**
   ```bash
   RID=$(sudo /usr/local/sbin/kovoctl console -- restaurant list | python3 -c "import json, sys; print(next(r['id'] for r in json.load(sys.stdin) if r['slug'] == sys.argv[1]))" $R2)
   echo $RID
   python3 /srv/kovo/current/tools/backup_migrator/migrate.py /srv/kovo/current/samples/web_lecarre.json --restaurant-id $RID --out /home/admin/kovo-move
   ```
   It prints `accounts: 7`, `data: 9 products, 70 lots (50 rebuilt from their delivery), 595 movements`, and writes 3 files into `/home/admin/kovo-move/`. **Read the report** before going on (`q` quits):
   ```bash
   less /home/admin/kovo-move/lecarre-report.md
   ```
4. **Restore the accounts, then the data.** Each one as a preview first (`--dry-run`), then for real:

   **[Server]**
   ```bash
   sudo /usr/local/sbin/kovoctl manage $R2 -- restore_backup accounts - --dry-run < /home/admin/kovo-move/lecarre-accounts.json
   sudo /usr/local/sbin/kovoctl manage $R2 -- restore_backup accounts - < /home/admin/kovo-move/lecarre-accounts.json
   sudo /usr/local/sbin/kovoctl manage $R2 -- restore_backup data - --dry-run < /home/admin/kovo-move/lecarre-data.json
   sudo /usr/local/sbin/kovoctl manage $R2 -- restore_backup data - < /home/admin/kovo-move/lecarre-data.json
   ```
   - The accounts: `Created 7 accounts, 5 of them choosing a new password`.
   - The data preview: `locations 4, categories 5, suppliers 6, articles 9, deliveries 26, lots 70, movements 595`, `Skipped: nothing`. The restore then prints each product's stock and each month's purchases: they match the report's tables.
5. **Delete the converted files** (on a real move they hold the staff's names and e-mails):

   **[Server]**
   ```bash
   rm -r /home/admin/kovo-move
   ```
6. **Console:** on Le Carré (test)'s page, **Create the owner's account**, then **Make a key**.
7. **App:** in the restaurant menu, **Connect another restaurant**, the new key, then the owner's first sign-in as in 11.2. You then find the restaurant as the web left it, with the "lot unknown" lines in History and the rebuilt lots in Inventory. The restored staff (5 people) each choose a new password at their first sign-in; the owner confirms each one in **Accounts**.

---

## 13. Optional: nightly backups and the restore drill
On the real server, backups go encrypted to 2 off-site repositories (Cloudflare R2 and a Storage Box). Here, a folder in the test server plays the off-site repository: the commands and checks are the same.

**[Server]**
```bash
sudo sh -c 'python3 -c "import secrets; print(secrets.token_urlsafe(48))" > /etc/kovo/backup/restic-password && chmod 0600 /etc/kovo/backup/restic-password'
sudo install -m 0600 /dev/null /etc/kovo/backup/repos/local.env
echo 'RESTIC_REPOSITORY=/var/lib/kovo/offsite-test' | sudo tee /etc/kovo/backup/repos/local.env > /dev/null
sudo sh -c 'set -a; . /etc/kovo/backup/repos/local.env; restic init --password-file /etc/kovo/backup/restic-password'
```
Then a backup now, the drill (restores last night's copy into a scratch database and compares its rows), and the platform's own backup:

**[Server]**
```bash
sudo /usr/local/sbin/kovoctl backup $R
sudo /usr/local/sbin/kovoctl drill $R
sudo /usr/local/sbin/kovoctl backup platform
sudo /usr/local/sbin/kovoctl status
```
- `backed up to 1 off-site repository(ies)`, then `restore drill passed (...)`.
- restic says `unable to open cache` when you run it by hand: that's only its cache folder, the backup is complete.
- `status` shows each restaurant's service, the age of its last backup and its last drill.

Without this step, the nightly timers (`kovo-backup@...`, `kovo-drill@...`) fail every night with "no off-site repository is set up". That's expected on a test server.

---

## 14. Optional: day-to-day commands to try
**[Server]**, with `R` set to the restaurant's address (10.1):

| What | Command |
|---|---|
| How everything is | `sudo /usr/local/sbin/kovoctl status` |
| A restaurant's log | `sudo journalctl -u kovo-restaurant@$R -n 50 --no-pager` |
| The console's log | `sudo journalctl -u kovo-console -n 50 --no-pager` |
| Suspend a restaurant (data kept, keys refused) | `sudo /usr/local/sbin/kovoctl suspend $R --reason "test"` |
| Bring it back | `sudo /usr/local/sbin/kovoctl resume $R` |
| A server command of the restaurant | `sudo /usr/local/sbin/kovoctl manage $R -- run_jobs` |
| An admin account, the way back in | `sudo /usr/local/sbin/kovoctl manage $R -- create_admin --email you@example.com --name "You"` |
| The console's operators | `sudo /usr/local/sbin/kovoctl console -- operator list` |

**While a restaurant is suspended**, its door answers `502` (its server is stopped). The notice the real server shows (`restaurant_suspended`) comes from kovoctl's Caddy file, which matches the restaurant's real name. See it from the server:

**[Server]**
```bash
curl -H "Host: $R.kovo.test" http://127.0.0.1/api/health/ready
```

### A new release
When you get a new version of this folder: zip it, copy it in (1.2 and 1.5), then install it under a new version name, here `2026.11.1`:

**[Server]**
```bash
cd /tmp && rm -rf /tmp/kovo-server && unzip -q kovo-server.zip
sudo mv /tmp/kovo-server /srv/kovo/releases/2026.11.1
sudo chown -R root:root /srv/kovo/releases/2026.11.1
sudo python3 -m venv /srv/kovo/releases/2026.11.1/venv
sudo /srv/kovo/releases/2026.11.1/venv/bin/pip install --require-hashes -r /srv/kovo/releases/2026.11.1/console/requirements.txt
sudo /srv/kovo/releases/2026.11.1/venv/bin/python -m compileall -q /srv/kovo/releases/2026.11.1
sudo /usr/local/sbin/kovoctl release /srv/kovo/releases/2026.11.1
```
For each restaurant, `release` backs up the database, runs the migrations, switches `/srv/kovo/current` only once all of them passed, restarts everything and checks it answers. It ends with `Release 2026.11.1 is live.` If `deploy/platform/bin/kovoctl` or `deploy/platform/systemd/` changed, install them again as in step 6.

---

## 15. Stopping, starting, starting over
**[Mac]**

| What | Command |
|---|---|
| Stop the test server (everything is kept) | `docker stop kovo-test` |
| Start it again (every service comes back by itself) | `docker start kovo-test` |
| Is it running? | `docker ps` |
| Delete it, with everything inside | `docker rm -f kovo-test` |
| Delete the image too | `docker image rm kovo-test-machine` |

Everything lives inside the container: deleting it deletes the databases, the settings and the backups. To start over, delete it and go back to step 1.4 (the image from 1.3 is reused).

---

## 16. When something goes wrong
| What you see | Why, and what to do |
|---|---|
| `failed to connect to the docker API ... check if the path is correct and if the daemon is running` | Docker Desktop isn't running: start it, wait for the whale icon to stop moving. |
| `docker run`: `port is already allocated` | Something on your Mac already uses 8090, 8091 or 8101-8103 (an old test server, or `app_sandbox.py`). `docker ps -a` lists the containers; stop the other one. |
| `systemctl is-system-running` says `offline` or `systemd` errors | The container was started without `--privileged`. Delete it (`docker rm -f kovo-test`) and run step 1.4 again. |
| `kovoctl must run as root: sudo kovoctl ...` | Put `sudo` in front. |
| `sudo: kovoctl: command not found` | Use the full path: `sudo /usr/local/sbin/kovoctl ...`. Before step 6 it isn't installed at all. |
| `kovoctl release` stops with `No module named 'segno'` | The release was installed with `server/requirements.txt`. Install `console/requirements.txt` into the same `venv` (step 4) and run `release` again. |
| `kovoctl: /etc/kovo/... is missing` | A settings file of step 5 is missing: run step 5's block again (its `setup.sql` then says the roles already exist: that's fine), then `sudo systemctl restart kovo-console kovo-activation` if step 6 was done. |
| `install`: `No restaurant "..." in the console: register it there first` | Register it in the console first (10.1), with exactly that address. |
| `install`: `... does not answer on port 8101` | `sudo journalctl -u kovo-restaurant@$R -n 50 --no-pager` tells why. |
| 10.3 ends with `Restaurant.DoesNotExist`, then `No restaurant with the address "..."` | `R` isn't the address you registered (for example still `restauranttest`), or isn't set in this shell. `R=<your address>`, then 10.3 again. |
| `curl http://127.0.0.1:8101/...` answers `400 Bad Request` | The restaurant still has its `https://` address (10.3 not done, or `kovoctl update` forgotten). |
| `curl` answers `502` | The restaurant's service is stopped (suspended, or it failed: see its log). |
| The console says the owner signs in at `https://<restaurant>.kovo.test`, and that address shows nothing | 10.3 wasn't done: do it, then the console shows `http://127.0.0.1:810x`. That address shows no page either until the web team's new web is installed: the owner signs in **in the app** (11.2). |
| The console's sign-in says the code is wrong | Each code works once, and only for about a minute. Use the next one. Check the setup key. |
| After **Activate**, the console lists the device, but the app says the server takes too long to answer, then that there's a connection problem | The app found the restaurant, then couldn't reach it at its address: almost always 10.3 not done (the restaurant's console page shows `https://...kovo.test`). Do 10.3, then tap **Activate** again within 10 minutes: the app asks for the restaurant's new address and finishes, without using another of the key's devices. Later than that, a new try uses one more. |
| The app says it can't reach the server | Is the container running (`docker ps`)? Did you start the app with `--dart-define=KOVO_ACTIVATION_URL=http://127.0.0.1:8091`? On Android: the `adb reverse` line of 11.1, for every port. |
| The app says the key isn't valid | Keys are refused while the restaurant is suspended, once expired, or once "Devices at most" is used up (each activation the console lists used one, even one that didn't finish). Make a new key; in the console you can **Revoke** the activations that never finished. |
| `restore_backup data`: refused because the stock isn't empty | A data restore only goes into an empty stock. Use a new restaurant, or empty this one from the app: Settings → Danger zone → Reset the database (type RESET, then the admin's password). |

---

## 17. How this test server differs from the real one
| Real server | This test server | Why |
|---|---|---|
| A rented Ubuntu 24.04 machine | A Docker container running Ubuntu 24.04 and systemd (`--privileged`) | Same system, same commands, on your Mac |
| HTTPS with a wildcard certificate (Caddy's Cloudflare build) | Plain HTTP, normal Caddy build | No domain or certificate on a Mac |
| Restaurants at `https://<restaurant>.<domain>` | At `http://127.0.0.1:810x`, set by hand in step 10.3 | The doors of step 1.4 |
| The console through an SSH tunnel | Through a door limited to your Mac | Same result: only you reach it |
| The release from `git clone` of a version tag | From the zip | Same folder layout |
| Off-site backups (R2 and a Storage Box) | A folder in the container (step 13) | Same commands and drill |
| `sudo` asks for your password | It doesn't | The test user has no password |
| Alerts to your phone (`KOVO_ALERT_URL`) | None | Nothing leaves your Mac |

What the test server doesn't check: the real DNS, certificates and firewall, and the speed of a real server.
