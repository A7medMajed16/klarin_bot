# Data Model: Social Sign-In and Account Setup

**Feature**: `001-social-auth-signup` | **Date**: 2026-12-07

Supabase owns `auth.users`, identities, sessions and password hashes. This feature adds two
tables of its own and a small set of app-side types.

## Server side (Supabase, `public` schema)

### `profiles` - one row per finished account

| Column | Type | Rules |
|---|---|---|
| `id` | `uuid` | Primary key, references `auth.users(id)`, `on delete cascade` |
| `username` | `text` | Not null, **unique, case-sensitive** (plain `text`, no `citext`, no lower-casing), must match `^[A-Za-z0-9._]{3,30}$` |
| `created_at` | `timestamptz` | Not null, default `now()` |

- **Setup state is derived**: a row exists ⇒ complete; no row ⇒ pending (research R5).
- **Row-level security: on.** One policy: a signed-in person may `select` the row where
  `id = auth.uid()`. There are **no** insert, update or delete policies; the row is only written
  by `complete_account_setup` below.
- Rows are removed with the auth user (`on delete cascade`).
- Reserved usernames (`klarin`, `klarinbot`, `admin`, `support`, `root`, `system`) are refused
  case-insensitively by `complete_account_setup` (FR-023); the rest of the username stays
  case-sensitive.

### `username_login_attempts` - attempt limiting (FR-021)

| Column | Type | Rules |
|---|---|---|
| `username` | `text` | Primary key; the text exactly as typed, whether or not it exists |
| `failures` | `integer` | Not null, default 0; consecutive wrong attempts |
| `locked_until` | `timestamptz` | Null unless 5 failures were reached |
| `updated_at` | `timestamptz` | Not null, default `now()` |

- **Row-level security: on, no policies.** Only the Edge Function (secret key) reads or writes.
- **Retention**: Only text that matches the username format is stored. Rows with no activity
  for 24 hours are deleted by the function on each call.
- State transitions: wrong password → `failures + 1`; reaching 5 → `locked_until = now() + 60 s`
  and `failures = 0`; correct password → row deleted; lock expired → treated as `failures = 0`.

### Database functions

| Function | Who may run it | Purpose |
|---|---|---|
| `is_username_available(candidate text) → boolean` | signed-in users only (execute revoked from `public` and `anon`) | Live feedback on the setup page. Runs as definer so it can see all usernames without exposing rows. |
| `complete_account_setup(chosen text) → profiles` | signed-in users only | Validates the rule, inserts the profile for `auth.uid()`, returns it. Raises unique violation (`23505`) when taken. Fails if the person already has a profile. |

Both functions are `security definer` with a fixed empty `search_path`.

## App side (Dart)

### Domain entities (`features/auth/domain/entities/`)

| Type | Fields / values | Notes |
|---|---|---|
| `AccountEntity` | `id`, `username` | A finished account. Equatable. |
| `AccountState` (enum) | `signedOut`, `setupPending`, `ready` | Drives routing (research R10). Carries an `AccountEntity?` only for `ready`. |
| `AuthProvider` (enum) | `google`, `apple` | Carries its own Supabase provider id and translation key (constitution: enums carry data). |
| `ProviderSignInOutcome` (enum) | `signedIn`, `cancelled` | Cancel is an outcome, not a failure (research R2). |
| Failures | `InvalidCredentialsFailure`, `TooManyAttemptsFailure(retryAfter)`, `UsernameTakenFailure`, `WeakPasswordFailure` | Extend the existing `Failure`. Each holds a localised message. |

### Params (`features/auth/domain/params/`)

| Type | Fields |
|---|---|
| `ProviderSignInParams` | `provider` |
| `UsernameSignInParams` | `username`, `password` |
| `CheckUsernameParams` | `username` |
| `AccountSetupParams` | `username`, `password` |

Params hold the password only for the duration of the call. They do not implement `toString`
with it, and are never logged (Principle VII).

### Data model (`features/auth/data/models/`)

`AccountModel` reads a `profiles` row (`id`, `username`) and converts to `AccountEntity`.

### Presentation state (one freezed class per cubit, one `StateStatus` per action)

| Cubit | Fields |
|---|---|
| `SessionCubit` | `resolveStatus: StateStatus<AccountState>`, `signOutStatus: StateStatus<void>` |
| `LoginCubit` | `providerSignInStatus: StateStatus<ProviderSignInOutcome>`, `activeProvider: AuthProvider?` (which button shows the spinner), `usernameSignInStatus: StateStatus<void>`, `lockedUntil: DateTime?` |
| `AccountSetupCubit` | `checkUsernameStatus: StateStatus<bool>`, `submitStatus: StateStatus<AccountEntity>`, `discardStatus: StateStatus<void>` |

## State transitions of a person

```text
signedOut ──provider approved──▶ setupPending ──setup submitted──▶ ready
    ▲                                 │                              │
    └────── back / discard ───────────┘          sign out / expired ─┘ (to signedOut)

signedOut ──username + password (existing account)──────────────────▶ ready
signedOut ──provider approved, profile already exists───────────────▶ ready
```

Rules: `setupPending → ready` only through `complete_account_setup`. `ready` is never reached
without a profile row. Every app start and every sign-in re-reads the state from the server.

## Validation rules (client mirrors server)

| Field | Rule | Where enforced |
|---|---|---|
| Username | 3-30 characters, letters, digits, `.`, `_`; case kept exactly | New `Validations.username`; database check constraint |
| Password | At least 8 characters; no confirmation field; reveal toggle | New `Validations.newPassword`; Supabase minimum length set to 8 |
| Uniqueness | Whole table, case-sensitive | Unique constraint (authoritative); availability function (feedback) |

The existing `Validations.password` (upper/lower/digit/symbol, 6-30) does not match FR-007 and
is **not** reused.
