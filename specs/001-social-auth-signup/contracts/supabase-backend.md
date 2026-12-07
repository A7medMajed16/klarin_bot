# Contract: Supabase project (server side)

**Feature**: `001-social-auth-signup` | Constitution Principle VII

The server pieces live in the repo under `supabase/` so the project can be recreated:

```text
supabase/
├── config.toml                          # verify_jwt = false for username-sign-in only
├── migrations/<timestamp>_auth_profiles.sql
└── functions/username-sign-in/index.ts  # + a Deno test file
```

No secret key is stored in any of these files. The function reads the secret Supabase injects
into its environment at run time.

## Project settings (dashboard, listed here so they are not forgotten)

| Setting | Value | Why |
|---|---|---|
| Google provider | On, with the web client ID | Sign-in with Google |
| Apple provider | On, with Services ID and key | Sign-in with Apple |
| Redirect allow-list | `klarinbot://login-callback` (plus web/macOS origins when used) | Return from the browser flow |
| Minimum password length | 8 | FR-007 |
| Secure password change | On | Keeps password change safe; fresh sign-in counts as recent |
| Require current password when updating | **Off** | Provider accounts have no current password (research R7) |
| Prevent leaked passwords | On if the plan allows it | Defence in depth |
| Email sign-up | Off | Constitution: no sign-up route besides Google and Apple |

## Database

Schema, policies and functions are specified in [data-model.md](../data-model.md). Contract
points the app relies on:

- `profiles`: select own row only. A missing row means setup is pending.
- `rpc('is_username_available', {candidate})` → `true` / `false`. Anonymous callers are refused.
- `rpc('complete_account_setup', {chosen})` → the new profile row; error code `23505` when the
  username is taken; other errors for invalid format or an existing profile.

## Edge Function `username-sign-in`

`POST {SUPABASE_URL}/functions/v1/username-sign-in`

Headers: `apikey: <publishable key>`, `Content-Type: application/json`. No user JWT (the person
is signed out). `verify_jwt = false`; the function validates the request itself.

Request:

```json
{ "username": "ahmed.k", "password": "••••••••" }
```

| Status | Body | Meaning |
|---|---|---|
| 200 | `{ "refresh_token": "…" }` | Credentials correct. The app adopts the session with this token. |
| 400 | `{ "error": "invalid_request" }` | Body missing fields or not the expected shape. The app never sends this normally. |
| 401 | `{ "error": "invalid_credentials" }` | Wrong password, unknown username, or account without a profile. **Identical for all three**, including response shape and (as far as practical) timing. |
| 429 | `{ "error": "too_many_attempts", "retry_after_seconds": 42 }` | Five consecutive failures for this username; paused for 60 seconds. |
| 5xx | `{ "error": "unavailable" }` | Anything unexpected. No internal detail is returned. |

Function behaviour:

1. Reject bodies that are not exactly two strings within sane length limits.
2. If the username does not match the username format, answer `401` without recording
   anything. If it is locked, answer `429` before touching anything else.
3. Look up the profile by exact (case-sensitive) username with the secret key, get the account's
   email. For an unknown username, do an equivalent password check against a throwaway address
   so both paths take similar time.
4. Check the password through the normal Supabase password sign-in. On failure, record it
   (`username_login_attempts`) and answer `401`. Rows with no activity for 24 hours are
   deleted on each call.
5. On success, clear the attempt record and return only the refresh token.
6. Never log the username-password pair, the email, or the tokens.

## What the app is allowed to hold

Only the **URL** and **publishable key**, supplied as build-time configuration (research R11).
The secret key exists only in the function's managed environment.
