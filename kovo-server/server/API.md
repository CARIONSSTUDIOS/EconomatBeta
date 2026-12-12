# Restaurant server API (batches 1 and 2)

One server per restaurant, at `https://<restaurant>.kovo-app.net`. Everything is JSON. The app's batches (4 to 9) and the web rework build on this list.

## Conventions
- **Signing in:**
  - The app sends `Authorization: Bearer <access>`.
  - The web signs in with `"cookie": true`. Its tokens then arrive as `HttpOnly` + `SameSite=Strict` cookies, and every write it sends must carry the header `X-Kovo-Request: 1`.
- **One session per person:** a new sign-in ends the previous one. A session idle for `session_idle_minutes` ends by itself. Access tokens last 30 minutes; renew them with `token/refresh/`.
- **Terms first:** until the person has accepted the current `terms_version`, every route answers `403 terms_not_accepted`. The only exceptions are sign-in, `me/`, `terms/`, logout and the public settings.
- **Errors** always look like `{"detail": "...", "code": "..."}`, sometimes with extra fields.
  - Translate by `code`.
  - Invalid fields come as `code: "invalid"` plus `fields`.
  - Stock rule refusals use HTTP 409.
- **Repeat-safe writes:** send `Idempotency-Key: <8–64 letters, digits, - or _>` on exits, deliveries, corrections and lot deletions. The same key sent again returns the first answer, with `Idempotent-Replay: true`.
- **Lists** that grow are paged: `?page=1&page_size=50` (at most 200). They answer `{results, count, page, page_size, has_next}`.
- **App version:** send `X-App-Version: 2.0.0`. A version older than the server's minimum gets `426 app_update_required`.
- **Enrolled devices** (batch 2): an app activated with a key sends its credential at sign-in, `X-Kovo-Device: <device id>.<secret>`. The session is then tied to that device: revoking the device signs it out at once. Signing in without the header still works for now. How a device gets activated and enrolled: `shared/activation/README.md`.
- **Today:** `today` (in the restaurant's time zone) comes with the settings, the stock list, the summary and the sync. Every stock rule uses it.
- **Prices** (`purchase_price`, totals, price suggestions) only appear for people holding `view_prices`. Anyone holding `validate_deliveries` has it too.

## Accounts `/api/accounts/`
| Method and path | Who | What |
|---|---|---|
| `POST login/` | anyone | `{email, password, terms_version?, cookie?}` → `{user, terms, access, refresh}`. Refusals: `invalid_credentials`, `new_password_required`, `account_pending`, `account_disabled`, `account_rejected`, `awaiting_approval`; with `X-Kovo-Device`, also `device_unknown` and `device_revoked` (401: activate the device again) |
| `POST logout/` | signed in | Ends the session (and clears the cookies) |
| `POST token/refresh/` | anyone | `{refresh}` or the cookie → `{access}` |
| `POST register/` | anyone | `{name, email, password, role: econome or cook, terms_version}` → a pending account |
| `POST restore-password/` | anyone | `{email, password}`: the owner of a `to_restore` account chooses a password, then waits for an admin |
| `GET, PATCH me/` | signed in | `{user, terms}`. PATCH: `name`, `email` |
| `GET, PUT, DELETE me/photo/` | signed in | PUT `{image: "data:image/jpeg;base64,..."}` (JPEG or PNG, at most 400 KB and 1024 px; its metadata is removed) |
| `POST terms/` | signed in | `{version}`: accepts the current terms |
| `POST change-password/` | signed in | `{current_password, new_password}` → new tokens |
| `GET, POST /` | admin | List of accounts (`?include_deleted=1`) / create one `{name, email, role, permissions?}`. It starts with no password (`to_restore`) |
| `GET, PATCH, DELETE <id>/` | admin | PATCH `name, email, role, status, permissions`. **No password field.** Statuses: approve, reject, disable, reactivate, confirm a restore, or ask for a new password (`to_restore`) |
| `GET, DELETE <id>/photo/` | admin (or the person) | |

## Restaurant `/api/system/`
| Method and path | Who | What |
|---|---|---|
| `GET settings/public/` | anyone | Name, language, time zone, today, currency, terms version, idle minutes, server version |
| `GET, PATCH settings/` | signed in / admin | Also: `label_format`, `lot_code_prefix`, `history_retention_days`, `support_access`. PATCH `name`, `currency {code, symbol, decimals, position}`, `time_zone`, `language`, `label_format`, `lot_code_prefix`, `history_retention_days` |
| `POST, DELETE support-access/` | admin | Opens support access for 48 hours `{reason?}`, or closes it |
| `GET audit/` | admin | The audit log, paged. `?action=account.` `?from=` `?to=` |
| `POST reset/` | admin | `{password}`: removes all stock data and the non-admin accounts |
| `GET /api/health/live` and `/api/health/ready` | anyone | For the server checks |

## Stock
| Method and path | Who | What |
|---|---|---|
| `GET, POST /api/categories/`, `PATCH, DELETE <id>/` | read: signed in; write: `manage_categories` or `edit_thresholds` | `mode` is `standard` or `fefo`; also `critical_threshold`, `soon_expires_days`, `auto_expiration_days`, `default_threshold` |
| `GET, POST /api/suppliers/`, `PATCH, DELETE <id>/` | `validate_deliveries` (read: also `view_prices`) | A supplier with history can't be deleted: turn it off with `is_active: false` |
| `GET, POST /api/locations/`, `PATCH, DELETE <id>/` | read: signed in; write: `manage_categories` | `code` like `ZN-FRIGO1` (made up if left empty). Each comes with its `qr` |
| `GET /api/locations/<id>/contents/` | signed in | The location's lots, earliest expiry first |
| `GET, POST /api/articles/` | read: signed in; write: `edit_stock` or `validate_deliveries` | Each product with its `quantity`, `status`, `next_expiry` and `open_lots`. Filters: `?q=` `?category=` `?status=` `?location=` |
| `GET, PATCH, DELETE /api/articles/<id>/` | PATCH: `edit_stock` or `edit_thresholds`; DELETE: `edit_stock` | GET is the product sheet, with its open lots. A product that ever had a lot can't be deleted |
| `GET /api/batches/` | signed in | Lots, paged. `?article=` `?include_closed=1` |
| `GET, DELETE /api/batches/<id>/` | DELETE: `edit_lots` | Deleting moves what's left out as a "deletion" in one step. The lot stays in the history |
| `POST /api/batches/<id>/correct/` | quantity: `edit_stock` or `edit_lots`; expiry: `edit_expiration_dates` or `edit_lots` | `{quantity?, expiry_date?, note?}` |
| `GET /api/batches/<id>/decision/?quantity=` | signed in | `{allowed, code, earlier_lot?}` |
| `POST /api/movements/` | `edit_stock` | `{type: kitchen_exit or loss, lot, quantity, note?}`. Refusals: `lot_expired`, `fefo_earlier_lot` (with `earlier_lot`), `quantity_exceeds_lot` (with `available`), `lot_used_up` |
| `GET /api/movements/` | `view_history` | History, paged. `?type=` `?article=` `?lot=` `?user=` `?from=` `?to=` `?q=`. Lines moved from the web may carry `details.from_web`: `deleted_lot` (the web had deleted their lot: show "lot unknown", without the lot's before and after) or `history_gap` (a correction line added at the move, where the web's history didn't add up) |
| `POST /api/scan/` | signed in | `{value, quantity?}`. Reads old `lecarre://` labels, new `kovo://<restaurant>/…` labels and plain codes. Answers `kind`: `lot` (with its `decision` and `suggestions`), `location` (with `contents`), `other_restaurant` or `unknown` |
| `GET /api/stock/summary/` | signed in | The dashboard: counts by status, lots expiring today and tomorrow, unread alerts, the 5 products that need attention |
| `GET /api/sync/?since=<cursor>` | signed in | Only what changed since the last sync, plus `deleted` ids. Send back the `cursor` you get. Without `since`, or when `full: true`, everything is sent |
| `GET /api/alerts/`, `POST <id>/read/`, `POST read-all/` | signed in | Kinds: `critical_stock`, `low_stock`, `expired`, `expiring_soon`, `price_change`. Write the message from `kind` + `params` |

## Deliveries and purchases
| Method and path | Who | What |
|---|---|---|
| `POST /api/deliveries/codes/` | `validate_deliveries` | `{lots: n}` → a new `reference` and `n` lot codes, to pre-fill the form |
| `POST /api/deliveries/` | `validate_deliveries` | `{supplier, delivered_at, reference?, note?, lines: [{article or new_product {name, category, threshold?, storage_location?}, quantity, unit_price?, expiry_date?, lot_code?}]}`. A code another device took in the meantime is replaced and listed in `changes`. Refusals: `supplier_unknown`, `supplier_inactive`, `delivery_date_in_future`, `expiry_required` (FEFO categories), `expiry_before_delivery` |
| `GET /api/deliveries/`, `<id>/` | `validate_deliveries` | Paged. `?from=` `?to=` `?supplier=` |
| `GET /api/deliveries/price-hint/?article=&supplier=` | `view_prices` | The last price paid to that supplier, shown as a hint |
| `GET /api/purchases/` | `view_prices` | Lots received over a period (default: the last 30 days), with totals by supplier and category. A lot of 0 portions isn't a purchase and isn't listed |
| `GET /api/purchases/prices/?article=` | `view_prices` | Each supplier's latest, lowest and highest price, and the last 30 priced lots |

## Backups `/api/backup/` (admin, with the password again)
| Method and path | What |
|---|---|
| `POST accounts/export/`, `POST data/export/` | `{password}` → a v2 file (`shared/backup/README.md`) |
| `POST accounts/restore/`, `POST data/restore/` | `{password, file, dry_run?, confirm_restaurant_name?}` |

## Devices `/api/devices/` (batch 2)
| Method and path | Who | What |
|---|---|---|
| `POST enrol/` | anyone | `{token}`: the enrolment token from the activation service, within 10 minutes → `{device, credential}`. The credential comes once: keep it in the Keychain or Keystore. Refusals: `enrolment_invalid`, `enrolment_expired`, `enrolment_used` (409), `enrolment_closed` (403, a server without an enrolment key) |
| `GET /` | admin | The enrolled devices: `name`, `platform`, `app_version`, `enrolled_at`, `last_seen_at`, and who is `signed_in` on each. `?include_revoked=1` |
| `PATCH <id>/` | admin | `{name}` |
| `POST <id>/revoke/` | admin | Revokes it and signs out whoever is on it. Kept in the list with `revoked_at` |

## The console's routes `/api/platform/` (batch 2)
Only the console calls them, from the same machine: Caddy answers 404 for them from the internet, and each request must carry the console's signature (`server/apps/platform/auth.py`). A server without `KOVO_PLATFORM_KEY` has none of them.

| Method and path | What |
|---|---|
| `GET status/` | Versions, migrations pending, account and device counts. Never anyone's data |
| `POST owner/` | `{email, name, operator}`: the owner's admin account, with no password (`to_restore`) |
| `POST owner/state/` | `{email}` → `{owner}` |
| `POST owner/confirm/` | `{email, operator}`: the owner chose a password (`restored`), and the operator checked it was them → `active` |
| `POST owner/refuse/` | `{email, operator}`: it wasn't them → back to `to_restore`, password removed |
| `GET devices/`, `POST devices/revoke/` | The devices, with their `activation_id`; `{activation_id, operator}` revokes one |

Each change is in the restaurant's audit log, as `Console: <operator>`.

## Commands on the server
| Command | When |
|---|---|
| `python manage.py run_jobs` | Every 15 minutes: refreshes the alerts, applies the retention period, removes old repeat keys and deletion marks |
| `python manage.py export_backup --out <folder>` | Nightly, next to the database dump |
| `python manage.py restore_backup accounts\|data <file or -> [--dry-run] [--confirm-name <name>]` | At the move from the web: restores the migrator's files, with the same checks as the routes, then prints each product's stock and each month's purchases |
| `python manage.py support_session start --operator <name> --reason <why>` / `end` | Before and after looking at a restaurant's data; refused unless the restaurant opened support access |
| `python manage.py create_admin --email <e-mail>` | A development admin, or the way back in |
| `python manage.py reset_sessions [--email]` | Ends open sessions |
