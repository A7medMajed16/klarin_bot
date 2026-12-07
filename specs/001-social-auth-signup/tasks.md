---

description: "Task list for Social Sign-In and Account Setup"
---

# Tasks: Social Sign-In and Account Setup

**Input**: Design documents from `/specs/001-social-auth-signup/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)

**Tests**: Included. The plan (research R14) calls for `flutter_test` with hand-written fakes (no mocking package), widget tests in both locales, SQL checks and a Deno test for the Edge Function.

**Organization**: Grouped by user story. US1 is the MVP; US2 and US3 add to it.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1, US2 or US3 (only in user story phases)
- Paths are relative to the repository root. Feature code lives in `lib/features/auth/` (abbreviated `auth/` below where obvious).

## Rules that apply to every task

- Follow the constitution (v1.3.0): widget classes only (no `_buildX()` methods), `SafeEmitter` cubits with one freezed state and a `StateStatus<T>` per action, relative imports, `AppColors`/`AppTypography` tokens, `'key'.tr()` for every string, `AppLogger` not `print`, no comments except for a non-obvious reason.
- **Before writing code that uses `supabase_flutter`, consult current docs through Context7** (library-docs rule).
- A password is never stored, logged, put in cubit state or included in `toString`.
- Never delete or hand-edit generated files (`*.freezed.dart`, `*.gr.dart`, `*.config.dart`, `assets.gen.dart`). After generator runs, review `git status` for unintended deletions.
- The Supabase secret key never appears in the app, tests, docs or git.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Dependency, configuration, assets, strings and server folder

- [ ] T001 Consult Context7 for the current `supabase_flutter` version and initialisation API, then add `supabase_flutter` to `pubspec.yaml` and run `flutter pub get`
- [ ] T002 [P] Create `env/app.example.json` with empty `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, and add `env/app.json` plus common key and env file patterns (`.env*`, `*.pem`, `*.p8`, `service_role*`) to `.gitignore`
- [ ] T003 [P] Create `lib/core/config/supabase_config.dart` reading `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` once from `String.fromEnvironment`, failing fast in debug with a clear message when either is empty
- [ ] T004 [P] Add `google_logo.svg` and `apple_logo.svg` to `lib/core/common/assets/images/`, exported per each provider's brand guidelines (no Figma or design-tool URLs)
- [ ] T005 [P] Add the `auth` key group (keys listed in `contracts/screens.md`, including `signed_in_as`, `too_many_attempts` with a seconds placeholder) to both `lib/core/localization/en-US.json` and `lib/core/localization/ar-EG.json`
- [ ] T006 [P] Add `accountSetup = '/account-setup'` and `chats = '/chats'` to `lib/core/routes/routes.dart` (`login` already exists)
- [ ] T007 [P] Create `supabase/config.toml` with `verify_jwt = false` for the `username-sign-in` function only
- [ ] T008 Get the owner's answers to D1 (browser flow vs native sheets), D2 (final app identifiers and scheme) and D3 (minimal Chats entry), and record them in the "Owner decisions" table of `specs/001-social-auth-signup/plan.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Domain contract, single Supabase datasource, session handling and the Chats destination. Everything every story needs.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T009 [P] Create `account_entity.dart`, `account_state.dart` (`signedOut`, `setupPending`, `ready`), `auth_provider.dart` (enum carrying provider id and translation key) and `provider_sign_in_outcome.dart` in `lib/features/auth/domain/entities/`
- [ ] T010 [P] Create `lib/features/auth/domain/entities/auth_failures.dart` with `InvalidCredentialsFailure`, `TooManyAttemptsFailure(retryAfter)`, `UsernameTakenFailure`, `WeakPasswordFailure` extending the existing `Failure`
- [ ] T011 [P] Create `provider_sign_in_params.dart`, `username_sign_in_params.dart`, `check_username_params.dart` and `account_setup_params.dart` in `lib/features/auth/domain/params/` (no `toString` that prints a password)
- [ ] T012 Create `lib/features/auth/domain/repositories/auth_repo.dart` with `getAccountState`, `watchAccountState` and `signOut` per `contracts/auth-domain.md`
- [ ] T013 [P] Create `get_account_state_usecase.dart`, `watch_account_state_usecase.dart` and `sign_out_usecase.dart` in `lib/features/auth/domain/usecases/` (`@injectable`, base types from `lib/core/utils/base/use_cases.dart`)
- [ ] T014 [P] Create `lib/features/auth/data/models/account_model.dart` mapping a `profiles` row (`id`, `username`) to `AccountEntity`
- [ ] T015 [P] Create `lib/core/config/secure_session_storage.dart`, a session `LocalStorage` backed by the existing `flutter_secure_storage` (research R9; Context7 for the current `LocalStorage` API)
- [ ] T016 Initialise Supabase in `lib/main.dart` (URL, publishable key, secure storage from T015) before `runApp`, and expose the client for injection with a `SupabaseClient` getter in `lib/core/dependency_injection/register_module.dart` (depends on T003, T015)
- [ ] T017 Create `lib/features/auth/data/datasources/remote_datasources/auth_remote_datasources.dart` (abstract + `@LazySingleton` impl, the only file importing `supabase_flutter`) with `getAccountState` (validates the restored session against the server, reads the `profiles` row), `watchAccountState` and `signOut` (ends the session, and clears the secure session store and every user-related key in `SP` from `lib/core/cache/storage/cache_helper.dart`, even when the server call fails) (depends on T014, T016)
- [ ] T018 Create `lib/features/auth/data/repositories/auth_repo_impl.dart` implementing T012, translating exceptions to `Either<Failure, T>` (no-connection and timeouts to `OfflineFailure`; never `ConnectionServerFailure` or `RequestCancelledFailure`) (depends on T012, T017)
- [ ] T019 Create `supabase/migrations/<timestamp>_auth_profiles.sql`: `profiles` table (case-sensitive unique `username`, format check `^[A-Za-z0-9._]{3,30}$`, `created_at`), row-level security on, select-own-row policy only (see `data-model.md`)
- [ ] T020 Create `session_cubit.dart` and `session_state.dart` (freezed, `resolveStatus` and `signOutStatus`) in `lib/features/auth/presentation/bloc/session_cubit/` with `start()`, `signOut()`, a subscription to `watchAccountState` cancelled in `close()` (depends on T013, T018)
- [ ] T021 Create the minimum Chats entry (after T020): `lib/features/chats/presentation/screens/chats_screen.dart` and `lib/features/chats/presentation/widgets/chats_widgets/{chats_body,chats_signed_in_header}.dart` showing "Signed in as @username" (a narrow `BlocSelector` on `SessionCubit`) and a sign-out control calling `SessionCubit.signOut()`
- [ ] T022 Create `test/features/auth/fakes/fake_auth_repo.dart` and `test/features/auth/session_cubit_test.dart` (after T020) covering signed-out, pending and ready states, an invalid restored session going to signed-out, the subscription closing, and device data being empty after sign-out
- [ ] T023 Run `drb` (freezed, injectable), review `git status` for deleted or unrelated generated files, and run `flutter analyze` on touched files

**Checkpoint**: Domain contract, datasource, repository and `SessionCubit` exist and are tested; no sign-in screen yet

---

## Phase 3: User Story 1 - Create an account with Google or Apple (Priority: P1) 🎯 MVP

**Goal**: A new person signs in with Google or Apple, lands on Account Setup, chooses a username and password, and reaches Chats showing "Signed in as @username".

**Independent Test**: Quickstart scenarios 1-6, 9, 10 and 14, plus check V1 (`quickstart.md`).

### Design gate

- [ ] T024 [US1] Fetch Login frame (Figma node 6:93) with the `figma-design-to-code` workflow, compose the Google/Apple buttons and the Account Setup page from existing components, and get the owner's visual approval before T033 and T034 (constitution "Design first" exception); afterwards update the Figma file to match what was built

### Implementation for User Story 1

- [ ] T025 [P] [US1] Add `username` (3-30, letters, digits, `.`, `_`, and refusing the reserved list `klarin`, `klarinbot`, `admin`, `support`, `root`, `system` compared case-insensitively, FR-023) and `newPassword` (minimum 8) rules to `lib/core/config/validations/validations.dart` using localised keys `auth.username_rule`, `auth.username_reserved` and `auth.password_rule` (add the new key to both locale files); leave the existing `password` rule untouched
- [ ] T026 [P] [US1] Create `supabase/migrations/<timestamp>_auth_setup_functions.sql` with `is_username_available` and `complete_account_setup` (security definer, empty search path, execute revoked from `public` and `anon`); both refuse the reserved usernames from T025 case-insensitively (FR-023)
- [ ] T027 [US1] Extend `auth_repo.dart` with `signInWithProvider`, `isUsernameAvailable` and `completeAccountSetup`
- [ ] T028 [P] [US1] Create `sign_in_with_provider_usecase.dart`, `check_username_available_usecase.dart` and `complete_account_setup_usecase.dart` in `lib/features/auth/domain/usecases/`
- [ ] T029 [US1] In `auth_remote_datasources.dart` add provider sign-in through the browser flow with the `klarinbot://login-callback` redirect, completing on the signed-in event or reporting "cancelled" when the app returns to the foreground with no session after a named grace constant (research R2); first confirm through Context7 that the browser flow uses PKCE, so an intercepted return link is useless without the verifier kept in the app, and raise it as an owner decision if it does not, plus `isUsernameAvailable` and `completeAccountSetup` (set password, then call the RPC) (depends on T026, T027)
- [ ] T030 [US1] In `auth_repo_impl.dart` implement the three methods, mapping `23505` to `UsernameTakenFailure`, password-policy errors to `WeakPasswordFailure`, cancel to `ProviderSignInOutcome.cancelled` (not a failure), and everything else per research R15 (depends on T029)
- [ ] T031 [P] [US1] Create `login_cubit.dart` and `login_state.dart` in `lib/features/auth/presentation/bloc/login_cubit/` with `signInWithProvider(AuthProvider)`, `providerSignInStatus`, `activeProvider`, ignoring taps while any login action is loading; run `drb` afterwards to generate the freezed state
- [ ] T032 [P] [US1] Create `account_setup_cubit.dart` and `account_setup_state.dart` in `lib/features/auth/presentation/bloc/account_setup_cubit/` with `checkUsername` (existing `Debouncer`), `submit` and their `StateStatus` fields, ignoring repeat submits; run `drb` afterwards to generate the freezed state
- [ ] T033 [P] [US1] Create `lib/features/auth/presentation/screens/login_screen.dart` (`@RoutePage`, `AutoRouteWrapper` with `BlocProvider`) and `lib/features/auth/presentation/widgets/login_widgets/{login_body,login_header,login_provider_buttons,login_provider_button}.dart`, with one parameterised provider button fed by `AuthProvider`, a spinner on the tapped button and a `BlocListener` with `listenWhen` showing failures (depends on T024, T031)
- [ ] T034 [P] [US1] Create `lib/features/auth/presentation/screens/account_setup_screen.dart` and `lib/features/auth/presentation/widgets/account_setup_widgets/{account_setup_body,account_setup_header,account_setup_form}.dart` using `CustomTextField`, `PassTextFormField` (reveal toggle) and `CustomButton`, with field-level errors, live availability feedback and a working state on Continue (depends on T024, T032)
- [ ] T035 [US1] Register Login, Account Setup and Chats routes in `lib/core/routes/app_router.dart` using the constants from T006
- [ ] T036 [US1] Run `drb` (routes, freezed, injectable, assets), review `git status`, run `flutter analyze` on touched files
- [ ] T037 [US1] Provide `SessionCubit` in `lib/main.dart`, add the single root `BlocListener` in `lib/app.dart` that `replaceAll`s to Login, Account Setup or Chats from the account state (uses the generated routes from T036), and call `SessionCubit.start()` when the splash animation ends in `lib/features/splash/presentation/widgets/splash_widgets/splash_body.dart`
- [ ] T038 [US1] Register the `klarinbot` URL scheme in `ios/Runner/Info.plist` and an intent filter in `android/app/src/main/AndroidManifest.xml` (use the final identifiers and scheme from T008)
- [ ] T039 [US1] Configure the Supabase project per `contracts/supabase-backend.md`: Google and Apple providers, redirect allow-list, minimum password length 8, "Secure password change" on, "Require current password" off, email sign-up off; apply both migrations to the test project
- [ ] T040 [P] [US1] Create `test/features/auth/validations_test.dart` for username and `newPassword` rules, including boundaries 2/3/30/31 characters, 7/8 characters, case kept, disallowed characters, and reserved names in any letter case (`Admin`, `KLARINBOT`)
- [ ] T041 [P] [US1] Create `test/features/auth/login_cubit_test.dart` and `test/features/auth/account_setup_cubit_test.dart` using the fake repo: cancel leaves no error, repeat taps ignored, taken username keeps typed text, setup failure leaves the person pending
- [ ] T042 [P] [US1] Create `test/features/auth/login_screen_test.dart` and `test/features/auth/account_setup_screen_test.dart` rendering both screens in `en-US` and `ar-EG` (including right-to-left) at widths 360 and 430 with no overflow
- [ ] T043 [P] [US1] Create `supabase/tests/profiles_rls.sql` checking that a signed-in person cannot read another person's profile, cannot insert or update `profiles` directly, `is_username_available` is refused to anonymous callers, a duplicate username is rejected case-sensitively, and reserved usernames are refused in any letter case
- [ ] T044 [US1] Run quickstart scenarios 1-6, 9, 10, 14 and check V1 on a device or simulator in both languages; record results in `specs/001-social-auth-signup/quickstart.md` notes

**Checkpoint**: User Story 1 works end to end and can be demonstrated as the MVP

---

## Phase 4: User Story 2 - Sign in again as a returning user (Priority: P2)

**Goal**: A returning person signs in with a provider (including a second provider with the same email) or with username and password, without seeing setup again.

**Independent Test**: Quickstart scenarios 11-13 and checks V2 and V3.

### Implementation for User Story 2

- [ ] T045 [P] [US2] Create `supabase/migrations/<timestamp>_username_login_attempts.sql` (table, row-level security on, **no** policies, as in `data-model.md`)
- [ ] T046 [P] [US2] Create `supabase/functions/username-sign-in/index.ts` per `contracts/supabase-backend.md`: validate body, 429 while locked, exact case-sensitive lookup with the managed secret key, equal-work path for unknown usernames, password sign-in, failure counting (5 then 60 seconds), clear on success, record an attempt only when the typed username matches the username format (garbage input is answered with the same 401 and not stored), delete attempt rows with no activity for 24 hours on each call, return only the refresh token, never log credentials or tokens (consult Context7 for the current Edge Function API)
- [ ] T047 [P] [US2] Create `supabase/functions/username-sign-in/index_test.ts` (Deno) covering identical 401 for unknown and wrong password, lock at the fifth failure, 429 with seconds, reset after success, malformed bodies, malformed usernames not being stored, and stale attempt rows being removed
- [ ] T048 [US2] Extend `auth_repo.dart` with `signInWithUsername` and create `lib/features/auth/domain/usecases/sign_in_with_username_usecase.dart`
- [ ] T049 [US2] In `auth_remote_datasources.dart` add `signInWithUsername` (invoke the function with the publishable key, adopt the returned session; Context7 for `setSession` and `functions.invoke` errors) (depends on T046, T048)
- [ ] T050 [US2] In `auth_repo_impl.dart` map 401 to `InvalidCredentialsFailure`, 429 to `TooManyAttemptsFailure(retryAfter)` and everything else per research R15 (depends on T049)
- [ ] T051 [US2] In `login_cubit.dart` and `login_state.dart` add `signInWithUsername`, `usernameSignInStatus` and `lockedUntil` with a countdown timer cancelled in `close()` (depends on T031, T050)
- [ ] T052 [P] [US2] Create `login_form.dart` (username and password fields, Sign In button disabled while paused or loading), `login_divider.dart` and `login_error_message.dart` in `lib/features/auth/presentation/widgets/login_widgets/` (depends on T024)
- [ ] T053 [US2] Add the divider and form to `login_body.dart` (depends on T033, T052)
- [ ] T054 [P] [US2] Extend `test/features/auth/login_cubit_test.dart` and `test/features/auth/login_screen_test.dart` for username sign-in, identical wrong-credentials message, countdown and re-enable after the pause
- [ ] T055 [US2] Apply the new migration and deploy the `username-sign-in` function to the test project (manual; no secret key stored anywhere)
- [ ] T056 [US2] Run `drb` if freezed or injectable files changed, review `git status`, run `flutter analyze` on touched files
- [ ] T057 [US2] Run quickstart scenarios 11-13 and checks V2 and V3; add a V3 case with an unverified provider email and record Supabase's actual linking behaviour against FR-022; add a check that a signed-in person cannot read any `username_login_attempts` row

**Checkpoint**: User Stories 1 and 2 both work independently

---

## Phase 5: User Story 3 - Finish an interrupted setup (Priority: P3)

**Goal**: A person who approved a provider but did not finish setup is returned to Account Setup, and can back out cleanly.

**Independent Test**: Quickstart scenarios 7, 8 and 17, and check V4.

### Implementation for User Story 3

- [ ] T058 [US3] Add `discard()` and `discardStatus` to `account_setup_cubit.dart` and `account_setup_state.dart`, calling `SignOutUsecase` (depends on T013, T032)
- [ ] T059 [US3] Handle the on-screen Back button and the system back gesture (`PopScope`) in `account_setup_screen.dart` and `account_setup_header.dart` so both call `discard()`; navigation to Login comes from the root listener (depends on T034, T058)
- [ ] T060 [P] [US3] Extend `test/features/auth/session_cubit_test.dart` and `test/features/auth/account_setup_cubit_test.dart` for: start with a pending session goes to setup pending, discard ends the session, expired restored session goes to signed-out
- [ ] T061 [US3] Run quickstart scenarios 7, 8 and 17 and check V4 on iOS, Android and web; record the outcome of the web storage check

**Checkpoint**: All three user stories work independently

---

## Phase 6: Polish & Cross-Cutting Concerns

- [ ] T062 [P] Review every `auth.*` string in both locale files for completeness and Arabic phrasing; confirm no letter spacing is applied to Arabic text on either screen (quickstart scenario 15)
- [ ] T063 [P] Add semantic labels and at least 48-point touch targets to every control on Login, Account Setup and the Chats entry (quickstart scenario 16)
- [ ] T064 Review logging and secrets: confirm no password, token or typed username reaches `AppLogger`, `lib/core/helper/core/bloc_observer.dart` or `safe_emitter.dart` output; search the diff and logs for keys and passwords (quickstart scenario 18)
- [ ] T065 [P] Walk through `checklists/security.md` item by item, correct `spec.md` where a requirement is unclear (for example CHK007, CHK012, CHK030), and leave the checkbox decisions to the reviewer
- [ ] T066 Run `flutter analyze`, `flutter test`, `deno test` and the SQL checks; run `drb` once more and review `git status`
- [ ] T067 Run the complete `quickstart.md` (all 21 scenarios and V1-V4)
- [ ] T068 Run `/speckit-constitution` to record that the Supabase configuration part of `TODO(CONFIG_DELIVERY)` and `TODO(USERNAME_LOOKUP)` are resolved by this feature and to revisit Principle VII's "only one datasource" wording for chat history

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: starts immediately; T008 (owner decisions) must finish before T038 and T039
- **Foundational (Phase 2)**: depends on Setup; blocks all stories
- **US1 (Phase 3)**: depends on Foundational; T024 (design approval) blocks T033 and T034
- **US2 (Phase 4)**: depends on Foundational; edits files created in US1 (`login_body.dart`, `login_cubit.dart`, datasource, repo), so run it after US1
- **US3 (Phase 5)**: depends on Foundational and the Account Setup screen from US1
- **Polish (Phase 6)**: after the stories you want to ship

### Within the stories

- Backend migration and function before the datasource methods that call them can be exercised
- Domain interface → usecase → datasource → repository impl → cubit → widgets → route registration → `drb`
- Tasks that edit `auth_remote_datasources.dart`, `auth_repo.dart`, `auth_repo_impl.dart`, `login_cubit.dart` or `login_body.dart` must run one after another (shared files, not marked [P])

### Parallel Opportunities

- Setup: T002-T007 together
- Foundational: T009-T011, T013-T015 together; T019 alongside the Dart work; T021 and T022 only after T020
- US1: T025, T026, T028, T031, T032 together; then T033 and T034 together; T040-T043 together
- US2: T045, T046, T047, T052 together
- Different stories by different people only after US1's shared files are in place

### Parallel Example: User Story 1

```text
Task: "Add username and newPassword rules in lib/core/config/validations/validations.dart"            (T025)
Task: "Create supabase/migrations/<timestamp>_auth_setup_functions.sql"                               (T026)
Task: "Create login_cubit.dart and login_state.dart in .../bloc/login_cubit/"                         (T031)
Task: "Create account_setup_cubit.dart and account_setup_state.dart in .../bloc/account_setup_cubit/" (T032)
```

---

## Implementation Strategy

### MVP First (User Story 1 only)

1. Phase 1 and Phase 2
2. Phase 3 (US1), including the design approval gate
3. **Stop and validate** with scenarios 1-6, 9, 10, 14 and V1
4. Demo as the MVP: new people can create an account with Google or Apple

### Incremental Delivery

1. Setup + Foundational → contract and session handling ready
2. US1 → account creation (MVP)
3. US2 → returning sign-in with a provider or username and password
4. US3 → interrupted setup and back-out
5. Polish → accessibility, language, security review, full quickstart

### Notes

- Provider setup (Google Cloud, Apple Developer) needs the final app identifiers (decision D2). Until then, T038, T039 and the on-device parts of T044 cannot be completed; everything else can be built and unit-tested with the fake repository.
- Commit after each task or logical group; end commit messages with the project's attribution line.
- Stop at any checkpoint to validate the story independently.
