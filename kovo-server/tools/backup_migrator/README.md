# Backup migrator: from the web to version 2

Used once per restaurant, at the move (plan §10). It turns the web's backup of one restaurant (`economat-tenant-backup`) into the two files the new restaurant server restores, and writes a report of everything it changed on the way.

Plain Python 3.12 or newer, nothing to install. It only reads the web file.

## Use
From `kovo/`:
```bash
python tools/backup_migrator/migrate.py lecarre.json --restaurant-id r_8k2m4q7x9w
```
- **`--restaurant-id`:** the restaurant's id, on its console page. Without it, the restore asks to type the restaurant's name, and the web's name and label sheet aren't applied.
- **`--out <folder>`:** where to write (default: the web file's folder).
- **`--time-zone`:** for the dates the web left empty (default: `Africa/Dakar`).

| It writes | |
|---|---|
| `lecarre-accounts.json` | Restored first |
| `lecarre-data.json` | Restored second |
| `lecarre-report.md` | What changed, and what to check after the restore |

Restore them with the server's `restore_backup` command (`deploy/platform/README.md`, "A restaurant moving from the web"), or from the restore screen once the app has it (batch 9).

## What changes on the way
| On the web | In the new system |
|---|---|
| Accounts | Whoever could sign in comes back without a password: they choose one, an admin confirms. Disabled and rejected accounts stay so. A file never holds a password. |
| Rights | `activate_lot` is gone: a lot is in service from its delivery. Someone left with no right holds their role's. |
| Photos | Kept when the server would keep them: JPEG or PNG, 16 to 1024 pixels a side, up to 400 KB. A link to an image elsewhere is left out. |
| Two names that differ only by case | The second gets " (2)": the new system tells names apart without case. |
| Lots | They keep their number and the code on their label. A lot without a code keeps `LC-<its number>`, as the web printed it. Lots "in reserve" are in service. |
| Lots the web deleted | Rebuilt from the delivery that lists them, and marked as deleted: they count in purchases again, not in stock. |
| Movements of a deleted lot | The web had dropped their lot. The lot's entry goes back on it, matched with its delivery line. The other movements stay together on one lot per product, `LOTS-SUPPRIMES-<number>`, shown as "lot unknown". Nothing is guessed. |
| Corrections | The web never wrote whether one added or removed: it's read from the lot's history. A history that doesn't add up gets one correction line at the move. |
| "Activation" movements | Left out. |
| A delivery without a supplier, without a date, or with a repeated reference | Attached to "Fournisseur inconnu (ancien système)", which is turned off; the day it was recorded; a suffix. |
| People who left | Their lines keep their name, without a link to an account. |
| Settings | The web's name (when one was set) and label sheet; F CFA. |
| Alerts, memberships, sale prices, a product's own shelf life | Not carried. The server works the alerts out again, and each restaurant has its own accounts. The new system has no sale price, and sets the shelf life per category: the report lists the products whose own differed. |

## Tests
- **The conversion, case by case, and the two web files.** From `kovo/`:
  ```bash
  python -m unittest discover -s tools/backup_migrator/tests
  ```
- **The server's tests** (`server/tests/test_web_migration.py`) restore what it makes through the server's routes and its command, on SQLite and PostgreSQL.
- **The two web files** in `tests/fixtures/` were made by the web's own code: `tests/make_web_fixtures.py` records ten weeks of made-up activity through its views, then calls its export.
- **`web_lecarre.truth.json`** says which lot each movement of a deleted lot was really on. The tests check that the migrator never puts a movement on the wrong lot.
