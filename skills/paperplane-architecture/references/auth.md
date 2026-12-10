# Sign-in and tokens: the detail

From the guide's `architecture/auth.md` (2026-11-30). Read when you write a guard, an API client, token storage or a call to another service. The rules in `SKILL.md` §5 still apply: the current sign-in stays until the product's issuer is live, and token code lives in one named place.

## Rules for everything (`auth.md` §1)

- Never build a login outside the issuer. **Never hold a signing secret**: tokens are signed with the issuer's private key and checked with its public keys, so a service that can check a token cannot create one.
- Use the shared token check for the language; do not write your own token parsing.

## Backend (`auth.md` §2)

- `auth/` holds the verifier (built once at start-up from config: issuer URL, this service's audience name), the guards (`requireUser`, `requireStaff(permission)`, `requireService(names)`) and the `caller` type (id, realm, role, permissions).
- The verifier fetches the issuer's keys from `<issuer>/.well-known/jwks.json`, caches them, and fetches again on an unknown key id; no call to the issuer per request.
- It accepts a token only when **all** hold: signed with ES256 by a known key; `iss` is your issuer; `aud` contains your service's name; `type` is `access`; not expired (`exp`: 15 minutes for users, 5 for staff and services; never extend it).
- Routes pick a guard; modules receive the `caller` as plain data and never read the `Authorization` header or the token. The user is `sub`; for a name or avatar, ask the service that owns users or keep a copy from its events, never read its tables. Per-user data stores the user id as plain text, with no foreign key into another service's database.
- Error codes: `AUTH_REQUIRED`, `AUTH_TOKEN_INVALID`, `AUTH_TOKEN_EXPIRED`, `AUTH_SECOND_FACTOR_REQUIRED` (401), `AUTH_WRONG_REALM`, `AUTH_FORBIDDEN` (403).

## App (`auth.md` §3)

- Only `auth/` touches tokens; the API client asks it for the current token. On `AUTH_TOKEN_EXPIRED` the API client asks `auth/` once, repeats the call, and signs the user out if the refresh fails; two calls failing at once share one refresh.
- The app never decodes the token to decide anything; who the user is comes from the server's "me" answer.
- **Hiding a button is not security.** The app's guard is for the user's convenience; the server's guard is the rule.
- Storage: mobile uses the device's secure storage (`expo-secure-store`, never `AsyncStorage`). Web: access token in memory, refresh token in the issuer's `HttpOnly`, `Secure` cookie, never `localStorage`, for a **new** web app now; an existing web app keeps its storage until the release that moves it onto its issuer, and lists it under "Where we depart".

## Service to service (`auth.md` §4)

- The caller gets a service token from the issuer with its own client id and secret (from its secrets, never in the repo), **caches it until shortly before expiry**, and sends it as `Authorization: Bearer`. This code lives in `clients/<service>`.
- The receiver uses `requireService("<caller name>")`. A user's token is not passed along; if the receiver needs the user, the caller sends the user's id in the body.
- Writes carry an `Idempotency-Key`.

## Token tests every service runs in CI (`auth.md` §5)

The shared kit's fixture (the issuer's public keys and a set of tokens) runs against the service's own verifier. Once the issuer is live, all must give:

| Token | Must give |
|---|---|
| valid user token for this service | accepted |
| expired | `AUTH_TOKEN_EXPIRED` |
| for another service (`aud` does not list you) | `AUTH_TOKEN_INVALID` |
| signed with a different algorithm (HS256) | `AUTH_TOKEN_INVALID` |
| signed by an unknown key that claims a real key id | `AUTH_TOKEN_INVALID` |
| user token on a staff route | `AUTH_WRONG_REALM` |
| staff token without the second factor | `AUTH_SECOND_FACTOR_REQUIRED` |
| user token on a service-only route | `AUTH_FORBIDDEN` |

## Before the first deploy (`auth.md` §6)

- [ ] One named place holds all token code (`auth/` in a new repo), and `ARCHITECTURE.md` names it
- [ ] No password check, no signing secret, no user table for sign-in in this repo
- [ ] Config has the issuer URL and this service's audience name; nothing is hard-coded
- [ ] Every route has a guard, or is listed as public in `ARCHITECTURE.md`
- [ ] The token tests above run in CI
- [ ] Calls to other services use a service token from `clients/`
