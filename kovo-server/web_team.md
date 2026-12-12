# Kovo server: guide for the web team

This folder is the new Kovo server, ready to run. This guide has three parts:

- **Part A, for you:** run the server on your computer and try it, in 5 minutes (one development server) or in 45 minutes (the whole platform in Docker).
- **Part B, for your Claude session:** everything needed to move today's web (`economat2-main`) onto this server: what changes, page by page, with the routes, the errors and the rights. Give it this file and this folder.
- **Part C:** a prompt to start that session.

It replaces the two earlier briefs, "Web Team Brief" (2026-10-30) and "Web Team Brief: The Move" (2026-10-31): everything they said is here, brought up to date.

---

# Part A: run it and try it

## A1. What's in this folder
| Path | What |
|---|---|
| `server/` | The restaurant server (Django 6, Python 3.12 or newer). One copy runs per restaurant, with its own database |
| `server/API.md` | Every route: who may call it, what it takes, what it answers |
| `console/` | The console (registers restaurants, owners, activation keys) and the public activation service |
| `shared/rules/stock_rules.json` | The stock rule cases the server and the app both pass |
| `shared/backup/README.md` | Backup format v2, and the encryption a downloaded file can get |
| `shared/activation/README.md` | From an activation key to a device or a browser on the restaurant's address |
| `deploy/platform/` | The real server: kovoctl, systemd units, Caddy, settings templates, the runbook |
| `deploy/local/Caddyfile` | One local address for your Next.js dev server and the API (A3) |
| `deploy/docker-test/` | The Docker test server of `local_test.md`, with `Caddyfile.web-dev` for your dev server (A4) |
| `deploy/demo/` | A demo server online, as in the earlier brief |
| `tools/backup_migrator/` | Today's web backups → the new system's 2 files, used once per restaurant at the move |
| `samples/web_lecarre.json` | A backup made by today's web: ten weeks of **made-up** activity (names, e-mails, amounts) |
| `samples/backup_crypto_vectors.json` | 3 encrypted files with their passphrase and contents, to check your encryption code |
| `local_test.md` | The whole platform in Docker, step by step |

Not in this folder: the tests, the development tools, the Flutter app.

## A2. Two ways to run it
| | Quick (A3) | Complete (A4) |
|---|---|---|
| What runs | One restaurant server, development mode, SQLite | Console, activation service, restaurant servers, PostgreSQL 18, Caddy, systemd: production mode |
| For | Building pages every day | Checking the real thing before a release: the activation page, the owner's first sign-in, devices, the Caddy rules |
| Time | 5 minutes | About 45 minutes the first time |
| Needs | Python 3.12+, Caddy (or Docker) | Docker Desktop |

## A3. Quick: one development server
macOS or Linux (on Windows, use WSL). From this folder's `server/`:

```bash
python3 --version
```
It must say 3.12 or newer.

```bash
python3 -m venv .venv
.venv/bin/pip install --require-hashes -r requirements.txt
export KOVO_TIME_ZONE=Africa/Dakar
.venv/bin/python manage.py migrate
.venv/bin/python manage.py create_admin --email you@example.com --name "You"
```
- No `.env` file is needed: without one, the server runs in development mode with a SQLite file, `server/dev.sqlite3`. Delete that file to start over.
- `create_admin` asks for a password twice, without showing it.
- `KOVO_TIME_ZONE` is the restaurant's starting time zone (the server's "today" follows it); admins change it later in Settings. Export it again in every new terminal.

**Made-up data (optional).** The restaurant "Le Carré" as today's web would hand it over: 9 products, 70 lots, 595 movements, 7 people.

```bash
.venv/bin/python ../tools/backup_migrator/migrate.py ../samples/web_lecarre.json --out ../../kovo-move
.venv/bin/python manage.py restore_backup accounts ../../kovo-move/lecarre-accounts.json --confirm-name "Le Carré"
.venv/bin/python manage.py restore_backup data ../../kovo-move/lecarre-data.json --confirm-name "Le Carré"
.venv/bin/python manage.py run_jobs
rm -r ../../kovo-move
```
- The restore prints `Created 7 accounts...`, then `Restored: locations 4, categories 5, suppliers 6, articles 9, deliveries 26, lots 70, movements 595` and `Skipped: nothing`.
- A data restore only goes into an empty stock: to load it again, delete `dev.sqlite3` and start from `migrate`.
- `run_jobs` works out the alerts (the real server runs it every 15 minutes).
- The 7 restored people have no password yet. Sign in as yourself (`create_admin`). To try the "choose a password" path, sign in with one of their e-mails (they're in `samples/web_lecarre.json`), then confirm it from your admin account in Accounts.

**Start the server:**
```bash
.venv/bin/python manage.py runserver 127.0.0.1:8000
```

**One address for the web and the API.** On the real server the page and `/api/` share one address, and the web's cookies depend on it. Locally, Caddy does the same: `/api/*` goes to Django on 8000, everything else to `npm run dev` on 3000.

In a second terminal, your web as usual:
```bash
npm run dev
```
In a third, from this folder, Caddy installed (`brew install caddy`):
```bash
caddy run --config deploy/local/Caddyfile
```
Or Caddy in Docker, from this folder (Docker reaches your computer as `host.docker.internal`):
```bash
sed 's/127\.0\.0\.1/host.docker.internal/g' deploy/local/Caddyfile > /tmp/kovo-local.Caddyfile
docker run --rm -p 127.0.0.1:8080:8080 -v /tmp/kovo-local.Caddyfile:/etc/caddy/Caddyfile:ro caddy:2
```
Then open **http://localhost:8080**.

**Development mode differs from a real server on purpose:** cookies aren't `Secure` (so plain HTTP works), the cache is per process, no device can enrol (`enrolment_closed`) and the console's routes are off. The rest is the same code.

**Check that the one address reaches the server:**
```bash
curl http://localhost:8080/api/health/ready
```
It prints `{"status": "ok"}`.

## A4. Complete: the whole platform in Docker
Follow `local_test.md` from step 1 to step 10 (and step 12 for the made-up data); its step 10.3, the restaurant's door address, is required. The app part (step 11) is optional for you. Then, for the web, in the test server's shell, with `R` set to the restaurant's address as in `local_test.md` step 10.1:

**1. Cookies over plain HTTP.** A real server marks its cookies `Secure` (HTTPS only), and this test server is plain HTTP:
```bash
echo 'COOKIE_SECURE=False' | sudo tee -a /etc/kovo/platform.env > /dev/null
sudo systemctl restart kovo-restaurant@$R
```
(Restart every restaurant you installed: `kovo-restaurant@<address>`.)

**2a. Try a build.** Build your static export (B11), then from your computer:
```bash
docker cp out/. kovo-test:/srv/kovo/web/current/
```
Open **http://127.0.0.1:8101**: the web, served by the restaurant's own address, exactly as on a real server. Each restaurant (8101, 8102, 8103) serves the same files.

**2b. Or develop against it.** Each restaurant's pages then come from `npm run dev` on your computer, and `/api/` from the restaurant's server. In the test server's shell:
```bash
sudo cp /srv/kovo/current/deploy/docker-test/Caddyfile.web-dev /etc/caddy/Caddyfile
sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
sudo systemctl reload caddy
```
Back to the built files: the same 3 commands with `deploy/docker-test/Caddyfile`.

**3. What only this setup shows:**
- **The browser's way in:** open `http://127.0.0.1:8091/#KOVO-XXXX-XXXX-XXXX-XXXX-XXXX` with a key from the console. The activation page (the console's, nothing to build) fills the key in, asks for the restaurant's address, and sends the browser there.
- **The owner's first sign-in:** after the console's "Create the owner's account", sign in on the web with the owner's e-mail: `new_password_required`, choose a password, `awaiting_approval`, then "Confirm: it was them" in the console, then sign in.
- **Production settings:** the database cache, Argon2 passwords, the login limits shared by every worker, Caddy's body limits (2 MB, 20 MB for the 2 restore routes), `/api/platform/` refused from outside.
- **A suspended restaurant:** `sudo /usr/local/sbin/kovoctl suspend $R --reason test`. Here its door answers 502; on a real server every `/api/` call answers `503 restaurant_suspended` (B6). `resume` brings it back.

---

# Part B: brief for your Claude session

## B1. The task
Move today's web (`economat2-main`, Next.js in `src/`) onto the new restaurant server in this folder. Every feature and the design stay. What changes is where the work happens:
- each restaurant has its own server and database, at its own address `https://<restaurant>.kovo-app.net`;
- the web becomes **static files** served from that same address, and the browser calls `/api/` there directly, signed in with cookies;
- the server checks every stock rule and works out every status, alert and price: the web shows them.

The Flutter app already runs on this server with every feature below; when in doubt, the server's code and `server/API.md` are the truth.

## B2. Ground rules
1. **Static export only:** `output: "export"`, no Node server in production. `src/app/api/` and `src/server/` are deleted, with `DJANGO_API_URL` and `DEFAULT_RESTAURANT_SLUG`.
2. **Relative URLs only** (`/api/...`): the same build serves every restaurant.
3. **The server decides.** No stock rule, status, alert or price computed in the browser for anything that is saved. `src/lib/stock-engine.ts` goes, or stays only for instant hints and then passes the 16 cases of `shared/rules/stock_rules.json` in a test.
4. **Terms first:** nothing is sent before the person accepts, except the one request that shows the page (`GET /api/system/settings/public/`).
5. **Translate by `code`**, never by `detail` (plain English for developers). French and English, as today.
6. **No secret, no address in the code:** no restaurant name, currency, `lecarre`, `F CFA` or `lecarre://` written in the code. They come from the settings.
7. **Today's production keeps running untouched until the move:** do the work on a branch. Don't change today's backup format (`economat-tenant-backup` version 1): the migrator reads it exactly as it is.

## B3. Read first, in this folder
1. `server/API.md`: every route, its rights, its refusals.
2. `server/config/urls.py`, then for each area `server/apps/<area>/urls.py`, `views.py` and, where present, `serializers.py`: the exact fields.
3. `server/apps/common/errors.py`: the error format. Every code a view can answer: `grep -rhoE "KovoError\('[a-z_]+'" server/apps`.
4. `server/apps/accounts/authentication.py` and `sessions.py`: cookies, the `X-Kovo-Request` header, idle sessions.
5. `server/apps/accounts/permissions.py`: the rights and each role's defaults.
6. `shared/rules/stock_rules.json` and `server/apps/batches/rules.py`: the rules.
7. `shared/backup/README.md`: backup files v2 and their optional encryption; `samples/backup_crypto_vectors.json` to test it.
8. `deploy/platform/Caddyfile`: how the web is served (`try_files ... /index.html`) and the body limits.

## B4. What changes
| | Today | New |
|---|---|---|
| Restaurants | One server for all, picked by the address or `X-Restaurant-Slug` | One server and one database per restaurant, at its own address |
| The web | A Next.js server calling Django for the browser (`src/app/api`, `src/server`) | Static files from the restaurant's address. The browser calls `/api/` there |
| Signing in | Tokens kept by the Next.js server | `HttpOnly`, `SameSite=Strict` cookies set by the server (`Secure` on HTTPS). Every write carries `X-Kovo-Request: 1` |
| Stock rules, statuses, alerts | Computed in the browser | Checked and computed by the server |
| Lots | "In reserve", then activated; deleting takes 2 calls | In service from their delivery; deleting is 1 call and the lot stays in the history |
| Expired lot | Blocked | Can only leave as a loss |
| Prices, Inventory | Everyone | Only with `view_prices` (anyone holding `validate_deliveries` has it) |
| Delivery form | Pre-filled from the last delivery | Empty fields, with hints to accept (B7) |
| Backups | One file, restored without password | Two files (accounts, then data), the admin's password, a preview, a checked fingerprint; optional encryption |
| Passwords | An admin can set anyone's | The person always chooses; an admin confirms |
| Terms | None | Accepted before anything else |
| Name, currency, QR prefix | Written in the code | From the server's settings; QR values come ready-made from the server |
| History | A delivery grouped in one row | One line per movement, paged, with the delivery's reference |

## B5. One request helper
- Calls relative paths, sends and expects JSON.
- On every write (`POST`, `PATCH`, `PUT`, `DELETE`): `Content-Type: application/json` and `X-Kovo-Request: 1`. Without it: `403 csrf_header_missing`. The page and the API share one address: cookies go along by themselves, no CORS and no `credentials` setting needed.
- `Idempotency-Key: <8 to 64 letters, digits, - or _>` on exits and losses, deliveries, lot corrections and lot deletions: `crypto.randomUUID()` made **once per action**, and the same one again on a retry. The server answers the same thing again, with `Idempotent-Replay: true`, instead of recording twice. A double click is the same action.
- Errors are always `{"detail": "...", "code": "..."}`, sometimes with more fields (`fields`, `earlier_lot`, `available`, `retry_after`).
- On `401`: one `POST /api/accounts/token/refresh/` (with `X-Kovo-Request: 1`, no body: the refresh cookie goes along), then the request again once; if that fails, the sign-in screen.
- On `403 terms_not_accepted`: the terms screen, then `POST /api/accounts/terms/ {version}`, then carry on.
- On `503 restaurant_suspended` or `410 restaurant_closed` (any route): say so, and stop retrying. These come from Caddy, not from Django.
- On `426 app_update_required`: only the app gets it (it sends `X-App-Version`); the web doesn't send that header.

## B6. Signing in and staying signed in
**Before signing in**
- **Reaching the restaurant.** People open `https://activate.kovo-app.net`, type the key their manager gave them (or open the key's link), and land on their restaurant's address, which they bookmark. That page is the console's: nothing to build.
- **Terms first.** The first screen shows the terms of use and the privacy notice with their version (`terms_version` in `GET /api/system/settings/public/`), then Accept or Decline. On Decline, nothing else loads. The app's texts, version 1, can be reused.
- **The restaurant's name and language** come from the same public settings.

**Signing in:** `POST /api/accounts/login/ {email, password, terms_version, cookie: true}` → `{user, terms}`. The tokens arrive as 2 cookies no script can read: `kovo_access` (path `/api/`, 30 minutes) and `kovo_refresh` (path `/api/accounts/token/refresh/`, 7 days).

| Refusal `code` | Show |
|---|---|
| `invalid_credentials` (401) | Wrong e-mail or password |
| `new_password_required` (403) | The "choose your password" form: `POST /api/accounts/restore-password/ {email, password, terms_version}` |
| `awaiting_approval` (403) | A password was chosen; an admin must confirm it |
| `account_pending`, `account_disabled`, `account_rejected` (403) | The account isn't active |
| `throttled` (429) | Too many tries: wait `retry_after` seconds |

- **A new restaurant's first sign-in is its owner's**, often on the web: the account starts without a password, so sign-in answers `new_password_required`; they choose one, then get `awaiting_approval` until we confirm from the console. It's the first thing a new client sees: make it clear.
- **After the move, everyone** comes back without a password and goes through the same path; their admin confirms each one in Accounts.
- **Requesting an account:** `POST /api/accounts/register/ {name, email, password, role: "econome" | "cook", terms_version}` → a pending account.
- **Remember the last e-mail** on the device (never the password), with "Forget".

**Staying signed in**
- **One session per person:** signing in elsewhere ends the first one, which then gets `401 session_invalid`: back to sign-in.
- **Refresh** while the page is in use: about every 20 minutes (the access cookie lasts 30). This replaces `/api/auth/ping`.
- **Idle logout:** after `session_idle_minutes` (public settings, 15 by default) without a request, the server ends the session (`session_expired`). Use the same value for the web's own idle logout.
- **Sign out:** `POST /api/accounts/logout/` clears both cookies.
- **Rights:** `user.effective_permissions` (at sign-in and in `GET /api/accounts/me/`) says what to show. The server checks every request anyway.

## B7. Page by page
**Dashboard**
- `GET /api/stock/summary/` → `today`, `products`, `by_status` (5 counts), `expiring_today`, `expiring_tomorrow`, `unread_alerts`, `needs_attention` (5 products). It replaces downloading everything every 25 seconds.
- **Today** is the server's (`today`, in the restaurant's time zone), never the device's date. When it changes (a page left open overnight), load the data again.
- **Alerts:** `GET /api/alerts/` (kinds `critical_stock`, `low_stock`, `expired`, `expiring_soon`, `price_change`; write the message from `kind` and `params`), `POST /api/alerts/<id>/read/`, `POST /api/alerts/read-all/`. This replaces `generateStockAlerts`.

**Stock**
- **List:** `GET /api/articles/` → `{today, results}`; each product with `quantity`, `status`, `next_expiry`, `open_lots` (a count), `min_threshold`, `category`, `storage_location`. Filters: `q`, `category`, `status`, `location`.
- **Statuses.** Products: `critical`, `expired`, `expiring_soon`, `low_stock`, `stable` (Critique, Expiré, Bientôt expiré, Seuil bas, Stable). Lots: `in_service`, `nearly_used_up`, `expired`, `used_up`.
- **Product sheet:** `GET /api/articles/<id>/`, with its open lots. Purchase prices only for `view_prices`.
- **Corrections:** a lot's quantity or expiry, `POST /api/batches/<id>/correct/ {quantity?, expiry_date?, note?}` (with an `Idempotency-Key`); the threshold and the storage location, `PATCH /api/articles/<id>/ {min_threshold}` or `{storage_location}`. The "En réserve / En service" choice goes.
- **A loss** (how an expired lot leaves): `POST /api/movements/ {type: "loss", lot, quantity, note?}`.
- **Deleting:** a lot, `DELETE /api/batches/<id>/` (one call; its history stays); a product, only if it never had a lot (`product_has_history`); a category, only when empty (`category_not_empty`).
- **Only what changed:** `GET /api/sync/?since=<cursor>` sends changes and `deleted` ids since the last call; keep the `cursor` it answers. Useful to refresh lists cheaply; optional for the web.

**Delivery** (plan §7: every field empty when the page opens and after each save, except the generated codes)
- **Codes:** `POST /api/deliveries/codes/ {lots: n}` → `{reference, lot_codes}` to pre-fill; ask again after each save.
- **Supplier:** from the list, with a Create button (`POST /api/suppliers/`). Unknown → `supplier_unknown`; turned off → `supplier_inactive`.
- **Date:** empty, with a "Today" button that uses the server's today. A future date: `delivery_date_in_future`.
- **Lines:** an existing product (`article`) or a new one (`new_product: {name, category, threshold?, storage_location?}`), with portions (`quantity`), `unit_price`, `expiry_date`, `lot_code`.
- **Unit price:** empty. The last price paid to that supplier shows as a hint with "Use" (`GET /api/deliveries/price-hint/?article=&supplier=`). Decimals follow the currency.
- **Expiry:** empty. If the category has `auto_expiration_days`, delivery date + those days shows as a hint to accept. Required in FEFO categories (`expiry_required`), never before the delivery (`expiry_before_delivery`).
- **Save:** `POST /api/deliveries/` with an `Idempotency-Key`. If another device took a lot code meanwhile, `changes` says what replaced it: show it. Then show the lots made, with Print.
- **Leaving** with something typed asks "Discard?". No draft survives.
- **Today's deliveries:** `GET /api/deliveries/?from=&to=&supplier=` (paged); one opens read-only, to print its labels again.

**Labels**
- Each lot's QR code holds its `qr` value **exactly as the server sends it**: `kovo://<restaurant>/lot/<code>`. A storage location's: `kovo://<restaurant>/zone/<code>`. `parseLotQrValue`, `createLotQrValue` and the `LC-`/`ZN-` patterns go.
- Sheets follow the saved `label_format`: `{preset_id, columns, rows, margin_mm, gutter_mm}`; presets of 2, 4, 6 and 8 labels per A4 page.

**Scan**
- Send what was read, as is: `POST /api/scan/ {value, quantity?}`. The server reads old `lecarre://` labels, new `kovo://` ones and typed codes.
- The answer's `kind`: `lot` (with `lot`, `product`, `decision`, `suggestions`), `location` (with its `contents`, earliest expiry first), `other_restaurant` (say which one), `unknown`.
- `decision.code`: `ok`, `lot_expired`, `fefo_earlier_lot` (with `earlier_lot`, the one to take first), `quantity_exceeds_lot` (with `available`), `lot_used_up`, `lot_deleted`.
- **Recording:** `POST /api/movements/ {type: "kitchen_exit" | "loss", lot, quantity, note?}` with an `Idempotency-Key`. Exits are checked again by the server (409 with the same codes). Lot activation is gone.

**Storage locations:** `/api/locations/` (list, create, rename, delete; `manage_categories`), each with its `code` (like `ZN-FRIGO1`, made up when left empty) and `qr`; `GET /api/locations/<id>/contents/`.

**Inventory** (only with `view_prices`)
- `GET /api/purchases/?from=&to=&supplier=&category=&article=&page=&page_size=` (at most 200 a page): lots received, with totals by supplier and category. A lot of 0 portions isn't a purchase and isn't listed.
- `GET /api/purchases/prices/?article=`: each supplier's latest, lowest and highest price, and the last 30 priced lots.
- Amounts with the settings' `currency` (`code`, `symbol`, `decimals`, `position` before or after). No "F CFA" in the code.

**History** (only with `view_history`)
- `GET /api/movements/` paged (`page`, `page_size` up to 200 → `{results, count, page, page_size, has_next}`), loaded a page at a time as the list scrolls.
- Filters: `type`, `article`, `lot`, `user`, `from`, `to`, `q`.
- Each line: type, date, product, lot, quantity, who; the lot's quantity before and after; a correction also shows the old and new expiry.
- Lines from the move may carry `details.from_web` (B10).

**Settings**
- `GET` and `PATCH /api/system/settings/` (admins): `name`, `currency {code: 3 letters, symbol: up to 8 characters, decimals: 0 to 3, position: "before" | "after"}`, `time_zone` (a zone name, e.g. Africa/Dakar), `language` (`fr`, `en`), `label_format` (`columns` 1–4, `rows` 1–8, `margin_mm` 8–30, `gutter_mm` 0–15), `lot_code_prefix` (1 to 6 letters or digits), `history_retention_days` (30 to 3650). Invalid values answer `field_invalid` or `field_out_of_range` with `field`.
- **Support access** (admins): `POST /api/system/support-access/ {reason?}` opens it for 48 hours; `DELETE` closes it. The settings show `support_access: {open, until, reason}`.
- **Audit log** (admins): `GET /api/system/audit/?action=&from=&to=&page=` (paged).
- **Reset** (admins): `POST /api/system/reset/ {password}`: removes all stock data and the non-admin accounts.

**Accounts and profile**
- No password field anywhere. A new account (`POST /api/accounts/ {name, email, role, permissions?}`, admins) starts without one (`to_restore`): its owner chooses it at sign-in, then an admin confirms it.
- Statuses: `pending`, `active`, `rejected`, `disabled`, `to_restore`, `restored`, `deleted`. `PATCH /api/accounts/<id>/ {status}`: approve or reject a request, disable or reactivate an account, confirm a chosen password (`restored` → `active`), refuse it or ask for a new one (`to_restore`). Refusals: `self_protected`, `last_admin`, `status_transition_invalid`, `email_taken`.
- Roles: `admin`, `econome`, `cook`; rights in B9.
- Photos: `PUT /api/accounts/me/photo/ {image: "data:image/jpeg;base64,..."}` (JPEG or PNG, at most 400 KB and 1024 px), `DELETE` to remove. Show with `<img src="/api/accounts/<id>/photo/?v=<photo_etag>">`. Only admins see other people's photos.
- Password change: `POST /api/accounts/change-password/ {current_password, new_password}`.

**Devices** (admins, a new page)
- `GET /api/devices/` (`?include_revoked=1` for the revoked ones too): each tablet or computer activated with a key, with `name`, `platform`, `app_version`, `enrolled_at`, `last_seen_at`, and who is `signed_in` on it.
- Rename: `PATCH /api/devices/<id>/ {name}`. Revoke a lost tablet: `POST /api/devices/<id>/revoke/` after a confirmation; whoever is on it is signed out at once.
- A browser is never enrolled: the web never calls `/api/devices/enrol/` (the app's), nor `/api/platform/` (the console's).

**Backups** (admins, with their password again)
- Two files, accounts first, then data: `POST /api/backup/accounts/export/ {password}`, `POST /api/backup/data/export/ {password}`.
- Restore: `POST /api/backup/accounts/restore/` then `/data/restore/` with `{password, file, dry_run: true}` first, to show the preview (counts, people missing), then without `dry_run`. Data restores only into an empty stock (`stock_not_empty`: reset first). Another restaurant's file: the admin types that restaurant's name (`confirm_restaurant_name`).
- Refusals: `password_incorrect`, `other_restaurant`, `backup_damaged`, `not_a_backup`, `stock_not_empty`.
- **Optional encryption of a downloaded file**, in the browser before saving: the format is in `shared/backup/README.md` (PBKDF2-SHA256, 600,000 iterations, AES-256-GCM, both in WebCrypto). Your code must open the 3 files of `samples/backup_crypto_vectors.json` with their passphrases, and the app must open yours: same envelope.

## B8. Today's Next.js routes and their replacements
All 19 routes under `src/app/api` go, with `src/server`. Server routes end with `/`, except the two health checks.

| Today | New |
|---|---|
| `POST /api/auth/login` | `POST /api/accounts/login/` with `"cookie": true` and `terms_version` |
| `POST /api/auth/logout` | `POST /api/accounts/logout/` |
| `POST /api/auth/password` | `POST /api/accounts/change-password/` |
| `POST /api/auth/ping` | `POST /api/accounts/token/refresh/` (about every 20 minutes) |
| `GET /api/stock` (everything at once) | `GET /api/stock/summary/` (dashboard), `GET /api/articles/` (list), `GET /api/articles/<id>/` (sheet), `GET /api/sync/?since=` (changes) |
| `GET /api/stock?history=true` | `GET /api/movements/` (paged) |
| `POST /api/stock/movement` | `POST /api/movements/` (`kitchen_exit` or `loss`) |
| `POST /api/stock/correction` | `POST /api/batches/<id>/correct/`; threshold: `PATCH /api/articles/<id>/` |
| `DELETE /api/stock/lot` | `DELETE /api/batches/<id>/` |
| `/api/stock/product` | `PATCH` and `DELETE /api/articles/<id>/` |
| `POST /api/scan` | `POST /api/scan/` |
| `/api/categories` | `/api/categories/`, `/api/categories/<id>/` |
| `/api/suppliers` | `/api/suppliers/`, `/api/suppliers/<id>/` |
| `/api/deliveries` | `GET` and `POST /api/deliveries/`, `POST /api/deliveries/codes/`, `GET /api/deliveries/price-hint/` |
| `/api/users` | `/api/accounts/`, `/api/accounts/<id>/`, `/api/accounts/register/`, `/api/accounts/restore-password/` |
| `/api/branding` | `GET /api/system/settings/public/` (before sign-in), `GET` and `PATCH /api/system/settings/` |
| `/api/locations` | `/api/locations/`, `/api/locations/<id>/`, `/api/locations/<id>/contents/` |
| `/api/backup` | `POST /api/backup/accounts/export/`, `/data/export/`, `/accounts/restore/`, `/data/restore/` |
| `POST /api/system/wipe` | `POST /api/system/reset/` with the admin's password |
| `/api/health` | `GET /api/health/live`, `GET /api/health/ready` |
| Inventory, computed in the browser | `GET /api/purchases/`, `GET /api/purchases/prices/` |
| Alerts, computed in the browser | `GET /api/alerts/` and the read marks |
| New | `POST /api/accounts/terms/`, `/api/accounts/me/photo/`, `/api/system/support-access/`, `GET /api/system/audit/`, `/api/devices/` |

Gone with no replacement: the `X-Restaurant-Slug` header, `DEFAULT_RESTAURANT_SLUG`, `/api/restaurants/storage/`, lot activation and the single-file backup.

## B9. Errors and rights
**HTTP statuses:** stock rule refusals use 409, too many tries 429, invalid fields 400 with `code: "invalid"` and `fields` (each field's message and code).

| Code (HTTP) | When |
|---|---|
| `session_invalid`, `session_expired`, `not_authenticated` (401) | The session ended: signed in elsewhere, logged out, idle |
| `terms_not_accepted` (403) | Show the terms again |
| `missing_permission`, `admin_only` (403) | Not allowed for this account |
| `csrf_header_missing` (403) | A write without `X-Kovo-Request: 1` |
| `lot_expired`, `fefo_earlier_lot`, `quantity_exceeds_lot`, `lot_used_up` (409) | The exit breaks a stock rule |
| `supplier_unknown`, `supplier_inactive`, `delivery_date_in_future`, `expiry_required`, `expiry_before_delivery`, `lines_required`, `too_many_lines`, `line_invalid`, `line_needs_product`, `product_unknown`, `category_unknown`, `location_unknown` | The delivery is refused; a line's error carries `line`, its position in `lines` (the first line is 1): show it on that line |
| `name_taken`, `code_taken`, `email_taken` | Already used |
| `product_has_history`, `category_not_empty`, `supplier_has_history` | Can't be deleted (a supplier with history is turned off with `is_active: false`) |
| `idempotency_key_invalid`, `idempotency_key_reused` (422) | A repeat-safe key is malformed, or was already used for a different request: make a new key per action |
| `password_incorrect` (403) | Export, restore or reset: wrong password |
| `password_too_short`, `password_too_weak`, `current_password_incorrect` | Choosing or changing a password |
| `photo_format`, `photo_too_large`, `photo_dimensions`, `photo_invalid` | The photo is refused |
| `field_required`, `field_invalid`, `field_out_of_range`, `field_too_long`, `field_too_small`, `field_too_large` | A value is missing or wrong; `field` names it |
| `throttled` (429) | Too many tries: wait `retry_after` seconds |
| `restaurant_suspended` (503), `restaurant_closed` (410) | Any route, while the restaurant is suspended or closed: say so, stop retrying |

**Rights** (`user.effective_permissions`):
| Right | Unlocks |
|---|---|
| `edit_stock` | Exits, losses, quantity corrections, new products |
| `edit_lots` | Deleting lots, any lot correction |
| `edit_expiration_dates` | Expiry date corrections |
| `edit_thresholds` | Thresholds and category rules |
| `manage_categories` | Categories and storage locations |
| `validate_deliveries` | Deliveries and suppliers, and so the prices |
| `view_prices` | Prices, Inventory, price suggestions |
| `view_history` | History |
| Admin role | All of the above, plus accounts, settings, devices, backups, reset, support access and the audit log |

Defaults when an account has no list of its own: an `econome` holds every right of the table; a `cook` holds `edit_stock`. `manage_users`, `approve_accounts` and `view_all_alerts` exist for the screens; managing accounts stays admin-only on the server. `activate_lot` is gone: leave it out of the rights editor.

## B10. The data after the move
Each restaurant moves on one evening: its web backup is converted (`tools/backup_migrator`), restored into its new server (accounts, then data) and checked. The data keeps its ids, codes and history, with these differences:

| What | In the new system | For the web |
|---|---|---|
| Accounts | Everyone who could sign in comes back without a password; disabled and rejected accounts stay so | "Choose a password" at sign-in is what every person sees first: make it clear |
| Lot codes | Each lot keeps its label's code; a lot without one keeps `LC-<number>`. Old `lecarre://lot/…` labels still scan | Nothing to do |
| Lots the web deleted | Rebuilt from their delivery, marked deleted; they count in purchases, not in stock | They show only where closed lots are listed (`?include_closed=1`) |
| "Lot unknown" entries | One per product, code `LOTS-SUPPRIMES-<number>`, deleted, 0 portions | In a list of closed lots, show it as "Lots supprimés (ancien système)", or leave out deleted lots of 0 portions |
| Deliveries without a supplier | Attached to "Fournisseur inconnu (ancien système)", turned off | It shows among inactive suppliers |
| Names differing only by case | The second gets " (2)", e.g. "viandes (2)" | Nothing to do |
| People who left | Their lines keep their name, with `user.id` empty | Show `user.name` as it is |

History lines may carry `details.from_web`:
- `deleted_lot`: a movement whose lot today's web had deleted (its `lot_code` is `LOTS-SUPPRIMES-<number>`). Show "Lot inconnu (ancien système)" instead of the lot code, and **no** before → after quantities: they mean nothing there.
- `history_gap`: one correction added at the move where a lot's history didn't add up. Note "Écart repris de l'ancien système", author "Reprise des données", no `user.id`. Show it like any correction.

`samples/web_lecarre.json` restored (A3) has both kinds, from August to October 2026.

## B11. Building and serving
- `output: "export"` in `next.config.mjs`; `npm run build` writes the whole site to `out/`. Outside `src/app/api` and `src/server`, today's pages use no server-only feature (no `next/headers`, server actions, middleware or `next/image`), so they export as they are.
- Caddy serves `out/` for every restaurant from `/srv/kovo/web/current/`, with `try_files {path} {path}.html {path}/index.html /index.html`: every unknown path gets `index.html`.
- Fix `npm run lint`, broken today. If a copy of the stock rules stays, add a test that runs the shared cases.
- Where the code lives: the plan keeps everything in one repository, `kovo/`, so the API and the rules can't drift apart. The web goes in `web/`, next to `server/` and `shared/`.

## B12. Done when
Against a server of A3 with the made-up data, then against the Docker platform of A4 with the build in `/srv/kovo/web/current/`:
- [ ] The first screen is the terms; Decline loads nothing else; Accept leads to sign-in.
- [ ] Sign-in sets the 2 cookies; a page reload keeps the session; signing in on a second browser ends the first one's session at its next request.
- [ ] A restored person's first sign-in: choose a password → waiting → confirmed by an admin in Accounts → signed in.
- [ ] Idle for `session_idle_minutes`: back to sign-in. The access cookie is refreshed while the page is used.
- [ ] Dashboard counts equal `GET /api/stock/summary/`; alerts mark read one by one and all at once.
- [ ] Stock list, filters and product sheet match the server; a quantity correction, an expiry correction, a threshold change, a lot deletion and a loss each work once, even double-clicked.
- [ ] A delivery with a new product, a FEFO line without expiry (refused, on its line), then with expiry: saved once even double-clicked; its labels print with `kovo://<restaurant>/lot/<code>`.
- [ ] Scan: a new label, an old `lecarre://` label, a location's code, a typed code, another restaurant's label; an expired lot can only leave as a loss; "another lot first" names the lot.
- [ ] Inventory and prices only with `view_prices`; History pages as it scrolls, with "Lot inconnu (ancien système)" lines.
- [ ] Settings: currency, time zone, language, label format, lot code prefix, retention; support access open and closed; the audit log pages.
- [ ] Accounts: create one (no password field), approve a request, disable, reactivate, ask for a new password, confirm a chosen one. Devices: rename and revoke.
- [ ] Backups: export both files; the dry run's preview; restore into an empty stock; an encrypted file opens with its passphrase, and the 3 sample vectors open.
- [ ] No request before Accept except the public settings; no `lecarre`, `F CFA`, `lecarre://` or restaurant id in the code; `npm run lint` passes.
- [ ] On the Docker platform: the activation page's link lands on the web, signed out; a suspended restaurant's answer is shown, not retried.

---

# Part C: a prompt to start your Claude session
Open Claude Code in the web's repository, with this folder next to it (for example `../kovo-server`), then paste:

```text
Read ../kovo-server/web_team.md, Part B, completely. Then read the files its section B3 lists, in that order.

Our task: move this Next.js web onto the new Kovo restaurant server described there, keeping every feature and the design. Follow Part B's ground rules (B2) strictly: static export, relative /api/ URLs, cookies with X-Kovo-Request on writes, Idempotency-Key where B5 says, the server decides every rule and status, terms first, translate by error code.

Before changing any code, write a plan: one stage per area (request helper and sign-in first, then each page of B7), what you delete (src/app/api, src/server, stock-engine.ts unless kept for hints), and how you will check each stage against a local server started as in Part A, section A3, with the made-up data. Wait for my go-ahead on the plan.

At each stage: run npm run lint and the build, try the pages against the local server, and tick the matching lines of B12. Work on a new branch; never touch today's production configuration or the old backup format.
```
