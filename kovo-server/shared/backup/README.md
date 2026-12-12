# Backup files, version 2

Made and checked by the restaurant server (`server/apps/backup`). The app (batch 9) and the web read and write the same files.

## The two files
| File | `header.format` | Body | Restore order |
|---|---|---|---|
| Accounts | `kovo-accounts` | `accounts`: id, name, email, role, status, rights, created_at, photo (data URL or null). **Never a password.** | 1st |
| Data | `kovo-data` | `data`: settings, locations, categories, suppliers, articles, deliveries, lots, movements, audit | 2nd |

Every file starts with a header:
```json
{
  "header": {
    "format": "kovo-data",
    "version": 2,
    "restaurant_id": "r_123",
    "restaurant_name": "Le Carré",
    "created_at": "2026-10-30T17:00:00.000000+00:00",
    "server_version": "1.0.0",
    "counts": {"lots": 120, "movements": 5400},
    "sha256": "64 hex characters"
  },
  "data": {}
}
```

## The fingerprint (`sha256`)
- It's the SHA-256 of the whole file **without** `header.sha256`, written with keys sorted, no spaces, UTF-8 (Python: `json.dumps(file, sort_keys=True, separators=(',', ':'), ensure_ascii=False)`).
- A file whose fingerprint doesn't match is refused (`backup_damaged`). Save the file exactly as received; a device doesn't need to compute the fingerprint itself.

## Restoring
- Both routes ask for the admin's password again, and accept `"dry_run": true` for a preview that writes nothing.
- **Accounts:** each account that could sign in comes back as `to_restore`: its owner chooses a new password at the login screen, and an admin confirms it. An e-mail that already exists here is kept as it is.
- **Data:** only on an empty stock (`stock_not_empty` otherwise), all or nothing, with the original ids. The preview lists who the file names but has no account here yet (`missing_people`): restore the accounts first.
- **Another restaurant's file** (`restaurant_id` differs): refused with `other_restaurant` and that restaurant's name, until the admin types that name in `confirm_restaurant_name`.

## Files converted from the web (batch 3)
`tools/backup_migrator` turns a web backup (`economat-tenant-backup`) into these two files, once per restaurant at the move. They're ordinary version 2 files, with three marks:
- **`header.restaurant_id`** is the restaurant's console id when it was given (`--restaurant-id`), otherwise `web:<its old address name>`: the restore then asks to type the restaurant's name.
- **`header.server_version`** is `backup_migrator 1.0`.
- **Some movements carry `details.from_web`:**
  - `deleted_lot`: the web had deleted their lot. They sit on a lot `LOTS-SUPPRIMES-<number>` (deleted, 0 portions), one per product. Show them as "lot unknown", without the lot's before and after.
  - `history_gap`: one correction line, at the move, where a lot's web history didn't add up to its stock.

## Encrypted copies (for the app and the web)
The automatic nightly backups are encrypted by the backup job (batch 2). A file a person downloads can also be encrypted with a passphrase. **The device does this before saving**, so the passphrase never reaches the server. Both clients use this envelope, built only from standard primitives (WebCrypto in browsers, the `cryptography` package in Dart):

```json
{
  "format": "kovo-encrypted",
  "version": 1,
  "kdf": {"name": "PBKDF2-SHA256", "iterations": 600000, "salt": "base64, 16 random bytes"},
  "cipher": {"name": "AES-256-GCM", "nonce": "base64, 12 random bytes"},
  "content": "base64(ciphertext + 16-byte tag) of the backup file's UTF-8 JSON"
}
```

- The key is 32 bytes from PBKDF2-SHA256 over the passphrase, the salt and the iterations.
- The GCM additional data is the ASCII string `kovo-encrypted/1`.
- A new salt and nonce are drawn for every file.
- To restore, the device decrypts, then sends the plain file. A wrong passphrase or a modified file fails the GCM check.
- Batch 9 adds test vectors, so the app and the web are checked against each other.
