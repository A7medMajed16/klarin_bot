# Research: Social Sign-In and Account Setup

**Feature**: `001-social-auth-signup` | **Date**: 2026-12-07

Supabase facts below were checked against Supabase's current documentation (through Context7)
on 2026-12-07. Items marked **Verify** could not be settled from documentation alone and are
turned into explicit checks in [quickstart.md](quickstart.md).

## R1. How Google and Apple sign-in reach Supabase

- **Decision**: Use Supabase's browser-based OAuth flow (`signInWithOAuth`) for both providers,
  returning to the app through a custom-scheme deep link (`klarinbot://login-callback`).
- **Rationale**: It needs no package beyond `supabase_flutter`, which the constitution already
  approves. The same code path serves iOS, Android, web and macOS, and Apple sign-in on Android
  and web needs the browser flow regardless. The constitution forbids adding other sign-in
  packages without approval.
- **Alternatives considered**:
  - Native sheets (`google_sign_in` + `sign_in_with_apple` + `crypto`, then
    `signInWithIdToken`). Better feel and explicit "cancelled" results, but three new packages
    (not approved), per-platform client IDs, nonce handling, and a browser flow is still needed
    for Apple on Android.
  - Both flows side by side. More code and more provider setup for no requirement in the spec.
- **Consequence**: Because every provider call goes through one datasource, switching to native
  sheets later changes that file only. Recorded as owner decision **D1**.

## R2. Detecting "cancelled" in the browser flow

- **Problem**: With the browser flow there is no callback when the person closes the provider
  page. The sign-in call returns as soon as the browser opens.
- **Decision**: The datasource waits for an `AuthSignedIn` event. If the app returns to the
  foreground and no session arrives within a short grace period (named constant, starting at
  2 seconds, tuned on a device), it reports a **cancelled outcome**.
- **Rationale**: Satisfies FR-015 (quiet return, no error) without a package. A deep link that
  arrives late is still handled, because the session event is what signs the person in.
- **Alternatives considered**: Leave the button loading until a timeout (violates FR-017's "ends
  when the action finishes"); show an error on timeout (violates FR-015).
- **Existing-code trap**: `safeEmitWith` returns without emitting for `isCancelled` failures and
  for `ConnectionServerFailure`, which would leave a status stuck on loading. So cancellation is
  modelled as a successful outcome value (`ProviderSignInOutcome.cancelled`), not a failure, and
  no-connection is reported as `OfflineFailure`, never `ConnectionServerFailure`.

## R3. Signing in with a username (TODO USERNAME_LOOKUP)

- **Problem**: Supabase password sign-in takes an email or phone. The person only knows a
  username, and FR-011 forbids revealing whether it exists.
- **Decision**: A Supabase Edge Function `username-sign-in` accepts `{username, password}`,
  finds the account's email server-side, performs the password sign-in, and returns the session
  tokens. The app adopts that session. The email is never sent to the device.
- **Rationale**:
  - A public lookup function (username → email) would leak emails and confirm which usernames
    exist, so it is rejected.
  - A made-up email per username would detach password sign-in from the provider email that the
    spec says it is tied to and would need a data migration if that ever changes.
  - The function is the natural home for FR-021 (attempt limiting), identical errors for unknown
    username and wrong password, and equal work for both so timing does not tell them apart.
- **Secrets**: The function runs with the project's secret key, which Supabase provides to
  functions automatically. It is never in the app or the repo, as Principle VII requires.
- **Platform check**: The function is called with the publishable key, which is not a JWT, so
  its `verify_jwt` setting is off and the function authorises the request itself. It accepts only
  the body described in the contract.
- **Alternatives considered**: Postgres function returning the email (leaks); client-side
  hashing/lookup (leaks); a username-only app-managed credential store (violates Principle VII).

## R4. Choosing a username and password during setup

- **Decision**: Three ordered client steps, all while signed in as the pending person:
  1. `is_username_available(candidate)` (database function, signed-in users only), for
     early feedback on the username field (FR-006).
  2. Set the password with `auth.updateUser(password:)`.
  3. `complete_account_setup(chosen)` (database function) inserts the profile row. The unique
     constraint is the real guard. A race that loses maps to "username taken".
- **Rationale**: The profile row is created last, so a failure in step 2 or 3 leaves the person
  in "pending" and they simply retry; nothing half-complete can reach Chats. The password is
  validated by Supabase itself before the username is claimed.
- **Why not one function that does both**: It would route the password through function code,
  which can be logged. Principle VII wants the password to go only to Supabase.
- **Alternatives considered**: Claim username first (a failed password step would leave a
  claimed username on an incomplete account, blocking retries with the same name).

## R5. How "setup complete" is stored

- **Decision**: `public.profiles` holds one row per finished account. **Row exists = setup
  complete; no row = setup pending.** No separate flag.
- **Rationale**: One fact cannot disagree with itself. Interrupted setup (Story 3) resolves
  automatically because the row is only written at the end. A person who backs out is signed
  out; the leftover sign-in record has no data attached and is harmless.

## R6. Linking Google and Apple by email

- **Decision**: Rely on Supabase's automatic linking of identities that share a verified email
  (spec assumption "One account per email"). No custom merge code.
- **Rationale**: Documented behaviour; building a merge would add risk without a requirement.
- **Verify (V3)**: Create an account with Google, then sign in with Apple using the same
  address, and confirm one user id and one profile (SC-006). Apple's private-relay address
  produces a separate account by design (spec edge case).

## R7. Setting a first password on a provider account

- **Facts**: Supabase can require recent sign-in (within 24 hours) or a reauthentication code
  for password changes ("Secure password change"), and can additionally require the current
  password ("Require current password when updating").
- **Decision**: Keep "Secure password change" on (a fresh setup counts as recent). Do **not**
  enable "Require current password when updating", because a provider-only account has no
  current password.
- **Verify (V1)**: Setting the first password after Google and Apple sign-in succeeds with
  these settings, and the person can then sign in with that email and password (provider
  emails arrive verified). Also set the project's minimum password length to 8 to match
  FR-007.

## R8. Attempt limiting (FR-021)

- **Decision**: Count consecutive wrong attempts in a table keyed by the typed username inside
  the Edge Function. At 5, answer `429` with the remaining wait; a correct password resets the
  count. Unknown usernames are counted the same way, so the lock reveals nothing. The table has
  row-level security on and no policies, so only the function can touch it.
- **Rationale**: Supabase's own per-IP limit protects the project but does not give the
  per-person "5 then one minute" behaviour FR-021 asks for.
- **Accepted trade-off**: Someone can deliberately lock a known username for a minute. Locking
  is short and bounded, and the alternative (no limit) is worse. Written into FR-021.
- **Table growth**: An attempt is recorded only when the typed text matches the username
  format, so arbitrary input is answered with the same `401` and never stored. Rows with no
  activity for 24 hours are deleted on each call, which bounds what an attacker can fill.
- **Reset rule**: The count resets after a correct sign-in or when the pause ends (FR-021).

## R8b. Reserved usernames and verified-email linking

- **Decision**: A short reserved list (`klarin`, `klarinbot`, `admin`, `support`, `root`,
  `system`) is refused case-insensitively in the client rule and in `complete_account_setup`
  (FR-023). Look-alike characters are already excluded by the allowed character set.
- **Decision**: Linking of Google and Apple sign-ins is required to depend on a verified
  provider email (FR-022). Whether Supabase's automatic linking already guarantees this is
  checked in V3 with an unverified-email case and its behaviour is recorded.
- **Sign-in return link**: The custom-scheme link can be claimed by another app on Android.
  The browser flow must use PKCE so an intercepted link is useless without the verifier kept
  in the app. Confirmed through Context7 when T029 is implemented; if it does not, this becomes
  an owner decision.

## R9. Session storage and restore

- **Decision**: `Supabase.initialize` restores the session at start. The app then asks the
  server for the account state (profile read), which also proves the session is valid. An
  expired session is refreshed by the client; a refresh that fails routes to Login.
  Session tokens are stored through a small `LocalStorage` implementation backed by
  `flutter_secure_storage`, already a dependency, instead of the plain default store.
- **Rationale**: Principle VII says a restored session is not trusted until checked, and
  tokens are credentials. No new package.
- **Verify (V4)**: Secure-storage-backed persistence works on web as well; if not, web keeps
  the default store and that is recorded as a platform exception.

## R10. Who decides which screen opens

- **Decision**: One `SessionCubit`, provided at the app root next to the existing theme
  cubit. It exposes the account state (signed out, setup pending, ready). A single listener at
  the app root turns that state into navigation (`replaceAll`). Splash calls `SessionCubit` once
  its animation finishes; nothing else navigates on account changes.
- **Rationale**: Satisfies Principle VII ("decided in one place") and also covers sign-out and
  an expired session at any time. The cubit holds the auth-state subscription and cancels it in
  `close()`.

## R11. Configuration delivery for Supabase (part of TODO CONFIG_DELIVERY)

- **Decision**: `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` are supplied at build time with
  `--dart-define-from-file=env/app.json`, read once in a single config class. `env/app.json`
  is git-ignored; `env/app.example.json` with empty values is tracked. Missing values stop the
  app at start in debug with a clear message.
- **Rationale**: No new package and nothing bundled as an asset. The project already lists
  `flutter_dotenv`, but a `.env` file would ship inside the app as an asset, so it is not used.
  This also closes the `.gitignore` gap the constitution recorded.
- **Not decided here**: Delivery of the Gemini key remains open (CONFIG_DELIVERY).

## R12. Platform setup that the code cannot do alone

- Custom URL scheme registered on iOS (`Info.plist`), Android (intent filter), and a redirect
  allow-list entry in the Supabase project; web and macOS use the same redirect list.
- Google: an OAuth client in Google Cloud and the provider switched on in Supabase.
- Apple: an Apple Developer account, a Services ID and a signing key, and the provider switched
  on in Supabase. Apple requires a working paid developer account.
- The app identifiers are still the Flutter defaults (`com.example.klarin_bot` on Android,
  `com.example.klarinBot` on iOS). Provider setup needs the final identifiers first. Owner
  decision **D2**.

## R13. Chats destination

- **Finding**: The Chats screen is not in the code yet (the `chats` folders are empty), though
  the spec treats it as unchanged.
- **Decision**: This feature adds only the minimum Chats entry the flow needs: a screen with the
  "Signed in as @username" line and a sign-out control (both from the design, FR-010), and no
  other content. The rest of Chats is a separate feature. Owner decision **D3**.

## R14. Testing (TODO TESTING_POLICY still open)

- **Decision**: Plain `flutter_test` with hand-written fakes for the domain contract, covering
  validators, `LoginCubit`, `AccountSetupCubit` and `SessionCubit`, plus widget tests for the
  two screens in both locales and both text directions. SQL and the Edge Function get their own
  checks (see quickstart). No mocking package is added.
- **Rationale**: Adding a mock library needs approval; fakes against a small interface are
  enough.

## R15. Error mapping

| Situation | Source | Mapped to | Shown as |
|---|---|---|---|
| Person closes provider page | R2 grace timer | outcome `cancelled` (not a failure) | nothing |
| No connection / timeout | network exception | `OfflineFailure` | `failures.no_internet` |
| Wrong username or password, unknown username | function `401` | `InvalidCredentialsFailure` | `auth.invalid_credentials` |
| Five wrong attempts | function `429` | `TooManyAttemptsFailure(retryAfter)` | `auth.too_many_attempts` with seconds |
| Username taken | SQL `23505` or availability `false` | `UsernameTakenFailure` | field error `auth.username_taken` |
| Password rejected by Supabase | password-policy error | `WeakPasswordFailure` | field error `auth.password_rejected` |
| Anything else | any | `ServerFailure` generic | `failures.unknown_error` |

Raw Supabase text never reaches the UI (Principle VII).
