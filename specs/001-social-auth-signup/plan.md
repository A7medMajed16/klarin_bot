# Implementation Plan: Social Sign-In and Account Setup

**Branch**: `001-social-auth-signup` | **Date**: 2026-12-07 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-social-auth-signup/spec.md`

## Summary

A person signs in with Google or Apple through Supabase; a first-time person then lands on a
separate Account Setup page to choose a username and password; returning people can use a
provider again or type a username and password. Supabase holds every account, session and
password. The app adds an `auth` feature (login and setup screens, three cubits, a domain
contract with one Supabase datasource), one app-root session cubit that decides which screen
opens, a small server side in the repo (`profiles` table, two database functions, one Edge
Function for username sign-in with attempt limiting), and the config and platform setup that
sign-in needs. Approach and reasons are in [research.md](research.md).

## Technical Context

**Language/Version**: Dart `^3.14.0`, Flutter (project's current stable)

**Primary Dependencies**: existing stack (`auto_route`, `flutter_bloc`, `get_it` + `injectable`,
`freezed`, `easy_localization`, `flutter_screenutil`, `flutter_svg`, `flutter_secure_storage`,
`dartz`, `equatable`) plus **one addition: `supabase_flutter`** (approved by the constitution).
No sign-in, mocking or crypto packages are added.

**Storage**: Supabase Postgres (`profiles`, `username_login_attempts`) for server data. Session
tokens on the device in `flutter_secure_storage`. No password is stored anywhere.

**Testing**: `flutter_test` with hand-written fakes (validators, three cubits, widget tests in both
locales and text directions); SQL and the Edge Function checked against a test project and with
`deno test`. See research R14 (TODO TESTING_POLICY stays open).

**Target Platform**: iOS and Android primarily; web and macOS projects exist and use the same
browser flow. Apple sign-in needs a developer account and final app identifiers (decision D2).

**Project Type**: Flutter mobile app with a small Supabase backend folder (`supabase/`).

**Performance Goals**: Login to Chats under 90 seconds for a new person, under 10 seconds for a
returning one (SC-001, SC-003). Username availability feedback within about a second of the
person pausing typing.

**Constraints**: Password only to Supabase, never stored or logged; email never shown or typed;
no sign-up path other than Google and Apple; secret key never in app or repo; every failure has
a localised message and a way to retry; Arabic and English with RTL; widths 360-430.

**Scale/Scope**: Two new screens, one minimal Chats entry, three cubits plus the session cubit,
seven use cases, one datasource, one migration, one Edge Function.

All earlier "NEEDS CLARIFICATION" items are resolved in research.md. Three owner decisions remain
that do not block planning but do block end-to-end trials (see "Owner decisions").

## Constitution Check

*Gate: passes before Phase 0 and re-checked after Phase 1 design. Constitution v1.3.0.*

| Principle / rule | Status | How the plan complies |
|---|---|---|
| I. Feature-first clean architecture | Pass | New code in `lib/features/auth/{data,domain,presentation}`; dependencies point inward; datasource returns plain values or throws, repository returns `Either`; one vertical slice per use case. Auth failures live in the feature (used by one feature only), not in `core/`. |
| II. Widgets are classes | Pass | Screen → body → section split in [screens.md](contracts/screens.md); provider button is one parameterised widget; no `_buildX()`. |
| III. Cubit and state discipline | Pass | `@injectable` cubits with `SafeEmitter`, one freezed state each, one `StateStatus` per action ([data-model.md](data-model.md)). Cancellation and no-connection are shaped to avoid the `safeEmitWith` swallow-and-stick trap (research R2). `SessionCubit` is provided at the root like the existing theme cubit and closes its subscription. |
| IV. Design-system fidelity | Pass with exception | Tokens and `brutalShadow` only. Login follows Figma 6:93. Provider buttons and Account Setup are composed from existing components under the constitution's "Design first" exception; owner approval of the composed design is required before building, and Figma must then be updated. |
| V. Bilingual by default | Pass | `auth` keys in both locale files; no letter spacing on Arabic; per-locale checks are in the quickstart. |
| VI. AI behind a boundary | Not affected | No Gemini change. |
| VII. Supabase authentication | Pass | One datasource references the client; domain contract in [auth-domain.md](contracts/auth-domain.md); URL and publishable key defined once; secret key only in the function's managed environment; RLS on both tables; password only to Supabase; restored session verified; routing decided in one place; sign-out clears session; failures mapped and non-specific; per-action status with repeat-tap guard. |
| Product Context | Pass | Flow Splash → Login → Setup → Chats; setup mandatory; usernames case-sensitive and never normalised; Login does not say sign-up is unavailable; no dead controls (microphone etc. are not part of this work). |
| Code standards | Pass | Only the approved package is added; relative imports; no `print` (use `AppLogger`); existing `Validations.password` is not reused because it contradicts FR-007. |
| Workflow gates | Pass | Context7 used for Supabase facts; secrets check applies to diffs (env example has empty values); `drb` to be run for freezed, injectable, auto_route and assets; analyzer clean is a done criterion. |

**Post-design re-check (after Phase 1)**: unchanged. The one new tension is noted below under
Complexity Tracking.

## Project Structure

### Documentation (this feature)

```text
specs/001-social-auth-signup/
├── plan.md              # This file
├── research.md          # Phase 0: decisions and reasons
├── data-model.md        # Phase 1: tables, entities, state, validation
├── quickstart.md        # Phase 1: how to validate end to end
├── contracts/
│   ├── auth-domain.md       # repository, use cases, cubit methods
│   ├── supabase-backend.md  # project settings, database, Edge Function
│   └── screens.md           # routes, screens, states, localisation keys
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks, not created here)
```

### Source Code (repository root)

```text
env/
├── app.example.json                 # tracked, empty values
└── app.json                         # git-ignored (SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY)

supabase/
├── config.toml
├── migrations/<timestamp>_*.sql     # profiles, setup functions, username_login_attempts
├── tests/profiles_rls.sql
└── functions/username-sign-in/{index.ts, index_test.ts}

lib/
├── main.dart                        # initialise Supabase config; provide SessionCubit
├── app.dart                         # root BlocListener: account state → navigation
├── core/
│   ├── config/supabase_config.dart  # URL + publishable key, read once from dart-defines
│   ├── config/secure_session_storage.dart    # session tokens in flutter_secure_storage
│   ├── config/validations/validations.dart   # add username and newPassword rules
│   ├── routes/{routes.dart, app_router.dart} # login, account-setup, chats routes
│   ├── localization/{en-US.json, ar-EG.json} # auth group
│   └── common/assets/images/{google_logo.svg, apple_logo.svg}
└── features/
    ├── splash/.../splash_body.dart  # on finish: SessionCubit.start()
    ├── auth/
    │   ├── data/
    │   │   ├── datasources/remote_datasources/auth_remote_datasources.dart
    │   │   ├── models/account_model.dart
    │   │   └── repositories/auth_repo_impl.dart
    │   ├── domain/
    │   │   ├── entities/{account_entity, account_state, auth_provider, provider_sign_in_outcome, auth_failures}.dart
    │   │   ├── params/{provider_sign_in, username_sign_in, check_username, account_setup}_params.dart
    │   │   ├── repositories/auth_repo.dart
    │   │   └── usecases/{sign_in_with_provider, sign_in_with_username, check_username_available,
    │   │                 complete_account_setup, get_account_state, watch_account_state, sign_out}_usecase.dart
    │   └── presentation/
    │       ├── bloc/{session_cubit, login_cubit, account_setup_cubit}/
    │       ├── screens/{login_screen, account_setup_screen}.dart
    │       └── widgets/{login_widgets, account_setup_widgets}/
    └── chats/presentation/screens/chats_screen.dart   # minimum entry only

ios/Runner/Info.plist                # URL scheme
android/app/src/main/AndroidManifest.xml   # intent filter
.gitignore                           # env/app.json and key files
pubspec.yaml                         # + supabase_flutter
test/features/auth/...               # validators, cubits, screens
```

**Structure Decision**: Standard feature-first layout from Principle I for `auth`, with `chats`
receiving a single screen. The server side sits in a top-level `supabase/` folder so the backend
can be recreated from the repo. `SessionCubit` lives in `auth` (the only feature that owns the
facts it exposes) and is provided at the app root so splash, router and Chats can use it without
the features importing each other's internals.

## Owner decisions (not blocking the design, blocking live trials)

| ID | Decision | Default taken in this plan |
|---|---|---|
| D1 | Browser-based provider flow, or native Google and Apple sheets (adds `google_sign_in`, `sign_in_with_apple`, `crypto`) | Browser-based; native can replace it inside the one datasource later |
| D2 | Final app identifiers and the deep-link scheme; Google Cloud and Apple Developer setup | `klarinbot://login-callback`; identifiers still `com.example.*`, so provider setup waits for the real ones |
| D3 | Chats screen is not built yet; accept a minimal entry (username line and sign-out) from this feature | Minimal entry, rest of Chats is a separate feature |

## Complexity Tracking

| Departure | Why needed | Simpler alternative rejected because |
|---|---|---|
| A server-side Edge Function and a `supabase/` folder in the repo | Password sign-in by username is impossible with Supabase's email/phone sign-in alone, and a public lookup would leak emails and confirm usernames (FR-011, Principle VII) | Public lookup function leaks data; invented email per username detaches password from provider email |
| Authentication single-datasource rule will conflict with future chat history in Supabase | Not a violation now | Recorded so the later Chats-persistence amendment (TODO CHAT_PERSISTENCE) revisits Principle VII's "only one datasource" wording |
| `supabase_config.dart` and `secure_session_storage.dart` in `lib/core/config/`, though only auth uses them | They run in `main.dart` before any feature exists, so they are app bootstrap code, and splash, the router and Chats all read the session they create | Under `features/auth/data/`, `main.dart` would import from inside a feature's data layer |
| Minimal `ChatsScreen` inside this feature | FR-010 and the routing target need a destination | Leaving no destination makes the flow untestable; building all of Chats is out of scope |
