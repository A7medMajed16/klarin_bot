# Quickstart: validating Social Sign-In and Account Setup

**Feature**: `001-social-auth-signup` | Run these after implementation. Details of the pieces are
in [data-model.md](data-model.md) and [contracts/](contracts/).

## Prerequisites

1. A Supabase project with the settings in
   [contracts/supabase-backend.md](contracts/supabase-backend.md), the migration applied and the
   `username-sign-in` function deployed. Use a **test project**, not production.
2. Google and Apple providers set up for the final app identifiers (owner decision D2). Apple
   needs a paid developer account.
3. `env/app.json` created from `env/app.example.json` with the project URL and publishable key.
   Never put the secret key here.
4. Generators run (`drb`) and `flutter analyze` clean.

## Run

```bash
flutter run --dart-define-from-file=env/app.json
flutter test
```

Backend checks (SQL and function) run against the test project with the Supabase CLI and
`deno test` in `supabase/functions/username-sign-in/`.

## Verification checks (answer the open "Verify" items from research.md)

| ID | Check | Expected |
|---|---|---|
| V1 | Sign in with Google as a new person, set a password on the setup page | Succeeds with "Secure password change" on and "Require current password" off; the same email and password then work for username sign-in |
| V2 | Read the Edge Function response for unknown user vs known user with wrong password | Same status, same body, response times within normal variation |
| V3 | Create an account with Google, sign out, sign in with Apple using the same email | One user id, one profile, no setup page (SC-006) |
| V4 | Restart the app on iOS, Android and web after signing in | Session restored and checked; on web, record whether secure storage works or the default is kept |

## Scenario walk-through (maps to the spec)

| # | Do this | Expect |
|---|---|---|
| 1 | Fresh install → Login → Continue with Google → approve | Account Setup opens; Chats cannot be reached (FR-003, SC-004) |
| 2 | Enter an available username and an 8+ character password → Continue | Chats opens showing "Signed in as @username" (FR-010) |
| 3 | Repeat 1-2 with Apple | Same path (US1 scenario 3) |
| 4 | On setup, enter a username that exists | Message on the field; text kept; page stays (FR-006) |
| 5 | Enter `ab`, `has space`, a 31-character name, a 7-character password | Specific rule shown before submit (FR-007) |
| 6 | Tap Continue five times quickly | One account, button shows working state (FR-017) |
| 7 | Approve Google, then force-quit on the setup page, reopen | Setup page again (US3, FR-013) |
| 8 | On setup tap Back | Login screen; attempt discarded (FR-014) |
| 9 | On Login open Google, then close the browser page | Back to Login, no message, buttons usable again (FR-015) |
| 10 | Turn on airplane mode, try each sign-in action | Localised plain message; typed text kept; retry works (FR-016) |
| 11 | Sign out, sign in with username and password | Chats opens (FR-011) |
| 12 | Wrong username, then right username with wrong password | Identical message in both cases |
| 13 | Five wrong attempts in a row | Pause message with seconds; works again after 60 seconds (FR-021) |
| 14 | `Ahmed.K` vs `ahmed.k` | Treated as different usernames (FR-005) |
| 15 | Switch to Arabic and English, check right-to-left mirroring and text at 360 and 430 width | No cut-off or overlap, no letter spacing on Arabic (FR-019, SC-007) |
| 16 | Screen reader on both screens | Every control has a readable name and a comfortable target (FR-020) |
| 17 | Expire the session (revoke it in the dashboard), reopen the app | Login, no crash |
| 18 | Search the repo and debug logs for the password you typed and for any secret key | Nothing found (Principle VII) |
| 19 | On setup, enter `admin`, `Admin` and `KLARINBOT` | Each is refused with a clear message (FR-023) |
| 20 | Sign in with Google and Apple using an address the provider reports as unverified | A separate account, not a linked one; record Supabase's actual behaviour (FR-022) |
| 21 | Send a username that is not in the username format to the sign-in function many times | Same `401` each time, and no rows appear in `username_login_attempts` |

## Done when

All twenty-one scenarios and V1-V4 pass, `flutter test` and `flutter analyze` are clean, and the
Supabase RLS check (a signed-in person cannot read another person's profile or any
`username_login_attempts` row) has been run.
