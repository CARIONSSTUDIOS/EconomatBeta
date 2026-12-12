# Activation: from a key to a signed-in device

How a tablet or a browser finds its restaurant (plan §2). The console makes the keys; the activation service, the restaurant servers and the app (`app/lib/api/activation_key.dart`, `app/lib/api/api_service.dart`) follow this page.

```
1. App  ──key────────────────▶ activation service   POST https://activate.kovo-app.net/api/activate/
        ◀─address, activation, enrolment token──
2. App  ──enrolment token────▶ restaurant server    POST https://<slug>.kovo-app.net/api/devices/enrol/
        ◀─device credential──
3. App  ──e-mail, password, X-Kovo-Device──▶ restaurant server   POST /api/accounts/login/
Later, only if the stored address stops answering:
4. App  ──activation id + locate secret──▶ activation service   POST /api/locate/
```

Daily work never goes through the activation service: a device talks to its restaurant only.

## The key
- `KOVO-` then 20 characters in groups of 4, e.g. `KOVO-7F3K-Q9PD-2XWM-HB4T-R8N3`.
- **Characters:** `23456789ABCDEFGHJKLMNPQRSTUVWXYZ`. Never 0, O, 1 or I.
- **19 random characters** (95 bits), then **a check character** (Luhn mod 32: each character is worth its position in that list).
- **Reading what was typed:**
  - capitals and small letters are the same;
  - spaces, dashes and line breaks are ignored;
  - a leading `KOVO` is the prefix. A key never contains an O, so it can't be part of the key.
- **Check on the device first, before sending anything.** The problems:
  - `length`: not 20 characters;
  - `character`: one that is never used;
  - `check`: a typo; every single wrong character and every swap of two neighbours is caught, except "2"↔"Z".
- **[key_cases.json](key_cases.json)** holds the cases. The console's tests and the app's must both pass them.
- **The QR code** holds `https://activate.kovo-app.net/#KOVO-…`.
  - A browser never sends what follows `#`: opened on a phone, the page fills the key in by itself.
  - The app's scanner reads the same link.

The key is an enrolment code, not a password: it only tells a device where its restaurant is. Signing in still needs an account.

## 1. `POST /api/activate/` (activation service)
```json
{"key": "KOVO-7F3K-Q9PD-2XWM-HB4T-R8N3", "kind": "device",
 "device": {"name": "iPad cuisine", "platform": "ipados", "app_version": "2.0.0"}}
```
- **`platform`:** `ios`, `ipados`, `android`, `macos`, `windows` or `linux`.
- **`name`:** 1 to 60 characters, shown to the restaurant's admins.

**Answer `201`:**
```json
{"restaurant": {"id": "r_…", "slug": "lecarre", "name": "Le Carré", "url": "https://lecarre.kovo-app.net"},
 "activation": {"id": "a_…", "locate_secret": "…"},
 "enrolment": {"token": "…", "expires_in": 600}}
```
- **Keep** `url`, `activation.id` and `locate_secret` in secure storage (Keychain or Keystore).
- **Then enrol** within 10 minutes (step 2).
- **`"kind": "web"`** (the activation page) answers only `restaurant`: a browser holds no device credential.

**Refusals:**
| Status, `code` | Meaning |
|---|---|
| 400 `key_typo` + `problem` | A typing mistake (see above). The device can show it without asking the server. |
| 400 `invalid_key` | The same answer for every other reason: unknown, revoked, expired, used up, restaurant not active |
| 400 `invalid` + `field` | A missing or wrong `device` field |
| 429 `throttled` + `retry_after` | 10 tries a minute, 50 a day per address |

## 2. `POST /api/devices/enrol/` (the restaurant server)
- **Send:** `{"token": "<enrolment.token>"}`.
- **Answer `201`:** `{"device": {...}, "credential": "dv_….<secret>"}`.
- **The credential comes once.** Keep it in secure storage, and send it at every sign-in as `X-Kovo-Device: <credential>`.
- **Refusals:**
  - `enrolment_expired`: more than 10 minutes. Activate again.
  - `enrolment_used` (409): this activation already enrolled. Activate again.
  - `enrolment_invalid`: a token for another restaurant, or a damaged one.

The token is a Django signature (`django.core.signing`, salt `kovo.enrol`). It's signed with the restaurant's enrolment key, which the console works out from its activation secret and the restaurant's id. The token holds:

| Field | |
|---|---|
| `r` | restaurant id |
| `a` | activation id |
| `n` | device name |
| `p` | platform |
| `v` | app version |

## 3. Signing in on the device
- **The device** sends the usual `POST /api/accounts/login/`, plus `X-Kovo-Device` (server `API.md`). The session is then tied to the device.
- **An admin revokes a device:** from the restaurant's Settings → Devices, or the console revokes its activation. Whoever is signed in on it is signed out at once.
- **Next sign-in from a revoked device:** `401 device_revoked`.
- **`device_unknown`:** the restaurant's data was restored elsewhere, or the credential is wrong.
- **Either answer:** the app forgets this activation and asks for a new key.

## 4. `POST /api/locate/` ("where is my restaurant now?")
- **When:** only when the stored address stops answering.
- **Send:** `{"activation_id": "a_…", "locate_secret": "…"}`.
- **Answer:** `{"restaurant": {..., "url": "...", "status": "active"}}`. A restaurant that moved comes back with its new `url`.
- **`status`:**

  | `status` | `url` | The app |
  |---|---|---|
  | `active` | the address | goes on |
  | `suspended` | kept | says the service is suspended, and tries again later |
  | `closed` | `null` | says the restaurant has closed its account |
- **Refusals:**
  - `401 invalid_activation`: an unknown or revoked activation, or a wrong secret.
  - 30 tries a minute per address.

## The restaurant's own answers while it isn't serving
While a restaurant is suspended or closed, Caddy answers its `/api/` routes with JSON, and its pages with a short notice in French and English:

| When | Status | `code` |
|---|---|---|
| Suspended | `503` | `restaurant_suspended` |
| Closed | `410` | `restaurant_closed` |

The app can show these straight away, without calling `locate`.

## In the app
- **Its first screen** is the terms (plan §13.2): nothing is sent before they're accepted, not even a key.
- **The key:** typed (checked on the device as it's typed, against `key_cases.json`), or read from its QR code, with the camera or from a picture, by zxing on the device (no network).
- **Kept in the Keychain (iOS, macOS) or the Keystore (Android), "this device only":** each restaurant's `url`, `activation.id`, `locate_secret` and the device credential. Sessions stay in memory and end with the app.
- **Several restaurants on one device** (idea 2): each one keeps its own session; switching doesn't sign anyone out.
- **When the stored address doesn't answer,** the sign-in page asks `locate` once: a new `url` is kept; `suspended` and `closed` are said plainly; `invalid_activation` forgets the restaurant.
- **`device_unknown` or `device_revoked` at sign-in** forgets the restaurant on the device, with a notice; a new key brings it back.
- **Its tests:** `app/test/activation_key_test.dart` runs `key_cases.json`; `app/test/activation_flow_test.dart` the whole flow against a fake; `tools/app_sandbox.py --check-app <device>` the real app against real servers.
