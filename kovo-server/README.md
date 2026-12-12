# Kovo server

Cuistock's new system, ready to run: one server and one database per restaurant, the console that registers them, and the public activation service (plan "New System and Production Plan", §1–§3). This is the server the Flutter app is built and tested against.

## Start here
| You want to | Read |
|---|---|
| Try the whole system on your Mac, in Docker, with the app | [local_test.md](local_test.md) |
| Build the web on it, or hand it to the web team's Claude session | [web_team.md](web_team.md) |
| Install the real platform server | [deploy/platform/README.md](deploy/platform/README.md) (see the note below) |
| Every route of the restaurant server | [server/API.md](server/API.md) |

## What's in it
| Folder | What |
|---|---|
| `server/` | The restaurant server (Django). Every route is in `server/API.md` |
| `console/` | The console (restaurants, owners, keys, devices) and the public activation service: one Django project, two processes |
| `shared/rules/` | The stock rule cases (`stock_rules.json`) the server and the app pass |
| `shared/backup/` | Backup format v2, and the encryption the app and the web add to downloaded files |
| `shared/activation/` | From an activation key to a signed-in device, and the key cases |
| `deploy/platform/` | The platform server: kovoctl, systemd units, Caddy, settings templates, the runbook |
| `deploy/docker-test/` | The Docker test server of `local_test.md` (never for real restaurants) |
| `deploy/local/` | One local address for the web's dev server and the API |
| `deploy/demo/` | A single demo server online |
| `tools/backup_migrator/` | Today's web backups → the new system's 2 files, used once per restaurant at the move |
| `samples/` | Made-up test material: a web backup (`web_lecarre.json`) and encrypted backup files with their passphrases (`backup_crypto_vectors.json`) |

**Left out of this copy on purpose:** the tests, the development tools (`app_sandbox.py`, `platform_check.py`, `requirements-dev.txt`), the Flutter app, virtual environments, databases and `.env` files. The full repository has them.

**Python:** 3.12 or newer. Every package is pinned with its hashes: install with `pip install --require-hashes -r console/requirements.txt` (the server's packages, plus `segno`, which the console and the activation service need to start). The runbook does the same; with `server/requirements.txt` alone, `kovoctl release` stops with `No module named 'segno'`.

**Never commit** `.env` files, a virtual environment or a database file: `.gitignore` leaves them out.
