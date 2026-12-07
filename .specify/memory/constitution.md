<!--
Sync Impact Report
- Version change: 1.2.0 → 1.3.0
- Bump rationale: MINOR. Adds a new principle (VII, Supabase authentication) and materially
  changes the Product Context section by allowing self-service sign-up. The reversed rule
  ("no sign-up", "Login takes a username only") lived in Product Context, not in a Core
  Principle, and no code had been built against it, so it is not treated as a MAJOR
  redefinition.
- Modified principles: none renamed or redefined (I-VI unchanged).
- Added principles:
  - VII. Authentication and User Data Through Supabase
- Modified sections:
  - Product Context: flow is now Splash → Login → Account Setup (first sign-in only) → Chats
    → New Chat → Conversation; Login offers Google, Apple and username + password; the rule
    "No self-service accounts" is replaced by "Account creation" and "Setup is mandatory";
    "Design first" gained an exception for composing the new screens from existing components.
  - Code Standards & Constraints: stack names Supabase; dependency approval note.
  - Development Workflow: secrets check covers Supabase keys and Principle VII.
- Removed rules: "The app MUST NOT contain sign-up or registration" and "Login: a single
  username field" (replaced as above).
- Source of the facts: the project owner's instruction "to allow sign-up and add Supabase",
  the Figma file "KlarinBot App UI", spec 001-social-auth-signup, and Supabase's current
  documentation (publishable vs secret keys, row-level security, session restore,
  automatic linking of identities with the same email).
- Follow-up TODOs (deferred, not ratified here):
  - Resolved: TODO(AUTH_BACKEND) - Supabase is the account service.
  - TODO(TESTING_POLICY): the repo has only the default test/widget_test.dart. No testing
    principle (TDD, coverage, required test types) is ratified yet.
  - TODO(README): README.md is still the Flutter boilerplate.
  - TODO(CONFIG_DELIVERY): renamed from GEMINI_KEY_DELIVERY. Decide how configuration reaches
    the app: the Gemini key (a secret) and the Supabase URL and publishable key (public by
    design). A server-side component, such as a Supabase Edge Function, is one possible home
    for the Gemini key; that is the owner's decision. Until decided, no secret may be added
    to the repo.
  - TODO(USERNAME_LOOKUP): Supabase password sign-in identifies an account by email or phone,
    not username. How a username maps to an account, and how that stays non-revealing, is a
    planning decision (see spec 001-social-auth-signup).
  - TODO(CHAT_PERSISTENCE): the Chats list shows past conversations, but where history is
    stored (device, Supabase, other) is undefined.
  - TODO(VOICE_SCOPE): the design shows microphone and speaker controls; whether and how they
    ship is undefined.
  - Repo gaps noted while amending (re-checked 2026-12-07): .gitignore has no entries for env
    or key files, and no Supabase package is in pubspec.yaml yet.
- Earlier history: 1.2.0 carried the owner's Flutter rules in full (Principles I-III, code
  standards, workflow). 1.1.0 added Principle VI, the Product Context section, the hard-shadow
  rule (IV) and per-message text direction (V). 1.0.0 was the initial ratification.
-->

# KlarinBot Constitution

## Core Principles

### I. Feature-First Clean Architecture

Application code MUST live in one of two places: `lib/core/` for code shared by more than one
feature, and `lib/features/<feature>/` for everything owned by a single feature. A feature
MUST be split into `data/`, `domain/` and `presentation/`.

A feature MUST use this layout, and a new feature MUST be modelled on an existing
neighbouring feature rather than invented from scratch:

```txt
lib/features/<feature>/
├── data/{datasources/remote_datasources, models, repositories}
├── domain/{entities, params, repositories, usecases}
└── presentation/
    ├── bloc/<name>_cubit/        # <name>_cubit.dart + <name>_state.dart
    ├── screens/                  # <name>_screen.dart
    └── widgets/<screen>_widgets/ # one folder per screen when the feature has several
```

`lib/core/` MUST be organised as `api/` (endpoints, interceptors, failures),
`common/widgets/<category>/` (buttons, display, feedback, inputs, navigation, selection,
sheets, system), `config/` (state status, safe emitter, pagination, extensions), `helper/`
(small static helpers grouped by area), `theme/`, and `utils/base/` (use case base, params).

- Dependencies MUST point inward: presentation → domain ← data. Domain code MUST NOT import
  models or datasources.
- Widgets MUST NOT call a use case, repository or HTTP client directly; they talk to a cubit.
- Datasources MUST NOT return `Either`; repositories translate to `Either<Failure, T>`.
- New work on an existing feature MUST extend that feature's repository, datasource, cubit and
  state. A second parallel one MUST NOT be created.
- Code used by exactly one feature MUST NOT be placed in `core/`; move it there only when a
  second feature needs it.
- API work (endpoint, datasource method, repository method, params, use case, cubit method)
  MUST be built as one vertical slice following the `create-usecase` convention. Endpoints
  are grouped by feature in `core/api/common/end_points.dart`.

Rationale: a predictable layout lets any feature be found, changed and tested without reading
the rest of the app, and keeps UI from coupling to transport details.

### II. Widgets Are Classes, Composed Top-Down

All UI MUST be built from widget classes. Helper methods that return `Widget`
(for example `_buildHeader()`) MUST NOT be used.

- A screen is split top-down: `<name>_screen.dart` (the `@RoutePage`, `Scaffold`, app bar and,
  when it needs a cubit, a `BlocProvider` supplied through `AutoRouteWrapper`) →
  `<name>_body.dart` (arranges sections: slivers, refresh, padding, spacing) → one file per
  section → list and item widgets. The screen file holds no layout logic.
- `StatefulWidget` MUST be used only when the widget owns a controller, timer or animation, and
  every such resource MUST be released in `dispose()`.
- Constructors MUST be `const` wherever possible, and public widgets MUST accept `super.key`.
- A piece of UI that appears twice MUST become one parameterised widget. Before writing a new
  widget, `lib/core/common/widgets/` and the feature's own `widgets/` folder MUST be checked for
  an existing one.
- Widgets MUST receive entities or primitives, never a whole state object or a cubit.
- A `build` method over roughly 60 lines MUST be split.
- A list and its item live in one file, the item as a private `_Name`. The item moves to its
  own public file when it passes roughly 80 lines or is reused elsewhere.
- Widgets used by one feature live in `features/<feature>/presentation/widgets/`. Widgets
  used by two or more features live in `core/common/widgets/<category>/` with a `custom_` or
  `app_` file prefix.
- Lists of API data MUST use `SliverList.separated` or `ListView.separated` with builders,
  never `children: list.map(...)`.
- Loading, failure and empty states MUST go through `SliversStateManager` with a shimmer
  placeholder, not hand-written `if (isLoading)` chains.
- Callbacks MUST read a cubit with `context.read<XCubit>()` and MUST NOT `watch` it.
- The project helpers MUST be used instead of re-implementing them: the `16.semiBold` style
  extensions, `8.verticalSpace`, `.toSliver()`, `.withSliverSpacing(8)`, `'key'.tr()` and
  `'msg'.showErrorToast()`.

Rationale: classes get their own element, can be `const`, rebuild independently and are easy to
locate, which keeps frames cheap and screens reviewable.

### III. Cubit and State Discipline

Presentation logic MUST live in cubits built on `flutter_bloc`, registered with `@injectable`
(never as a singleton) and mixing in `SafeEmitter<State>`. Use cases MUST be injected as
private final fields.

- A cubit MUST contain logic only: no `BuildContext`, widgets, navigation, dialogs or toasts.
  Side effects MUST be handled in a `BlocListener` with `listenWhen`.
- State MUST be one `freezed` class with fields, not a union of states. Each async operation
  MUST get its own `StateStatus<T>` field named `<action>Status`.
- Calls that can fail MUST go through `safeEmitWith<T>()`, or `safeEmitMapped<C, T>()` when
  the stored type differs from the returned type, never hand-written try/catch with manual
  loading, success and failure emits. A status field MUST default to `StateStatus<T>.initial()`.
  An action that belongs to one list item MUST pass `index:` so only that item shows a loader.
- Every `BlocBuilder`, `BlocListener` and `BlocSelector` MUST narrow rebuilds with `buildWhen`,
  `listenWhen` or a selector, and MUST sit as low in the tree as possible.
- Anything a cubit opens (subscriptions, timers, cancel tokens) MUST be closed in `close()`.
- Business rules MUST NOT be computed in widgets; they belong in the entity, an extension or a
  helper in `core/helper/`.
- Paginated lists MUST use `PaginatedMixin` with `fetchPaginated(...)` and `isRefresh`; the UI
  reads `hasMore` from the cubit.
- Pure UI selections (selected tab, filter, date range) MAY be plain state fields, or
  `StateStatus.updateUi(data:)` where the project already does so for the same kind of value.
- Independent loads for one screen MUST run in parallel with `Future.wait` inside one method
  such as `getAllData()`.
- A cubit method MUST do one thing. A method with more than one condition or a nested block
  MUST be split into small private methods with clear names.

Rationale: a uniform state shape makes loading, error and empty handling identical on every
screen and keeps rebuilds scoped to what changed.

### IV. Design-System Fidelity

Screens MUST be implemented from the approved Figma design and MUST visually match it, using
the project's tokens instead of raw values.

- Colors MUST come from `AppColors`, text styles from the `AppTypography` extensions
  (`16.semiBold`, `14.medium`, …) and spacing from `flutter_screenutil` helpers.
  Raw `Color(0x…)` literals and hand-built `TextStyle`s MUST NOT appear in feature code.
- A value used by the design that has no token MUST be added to `AppColors` or
  `AppTypography` first, then used.
- The visual language is solid dark outlines with hard, unblurred offset shadows on a white
  and light-grey surface with one accent blue. Shadows MUST use the shared `brutalShadow`
  tokens. Blurred or soft drop shadows MUST NOT be introduced.
- Static brand assets (SVG/PNG) MUST be the files exported from the design, stored under
  `lib/core/common/assets/`, and referenced through the generated asset accessors or a single
  shared constant. Temporary design-tool URLs MUST NOT remain in code.
- Existing shared widgets and tokens MUST be reused before new ones are created.
- Motion MUST use named constants for durations and curves (for example a timeline class)
  rather than scattered magic numbers, and MUST NOT run any longer than needed to read the
  screen.

Rationale: the design is the contract with the user; tokens keep the app consistent and let a
brand change land in one place.

### V. Bilingual by Default

The app ships in Arabic and English. Every user-visible string MUST be localised.

- Strings MUST be added as keys in both `lib/core/localization/en-US.json` and
  `lib/core/localization/ar-EG.json` and read with `'key'.tr()`. Hard-coded user-facing
  strings MUST NOT appear in widgets. The brand name (`AppStrings.appName`) is the only
  permitted literal.
- UI MUST be checked in both locales and both text directions before it is considered done.
- Typography MUST resolve the font family from the active locale through `AppTypography`
  (Space Grotesk for English, Somar Sans for Arabic) unless a design deliberately fixes a
  brand font.
- Letter-spacing and other tracking MUST NOT be applied to Arabic text, because it breaks
  letter joining.
- Text written by the user or returned by the model is content, not UI copy. It MUST be shown
  as received (never run through localisation or translated by the app), and each message
  bubble MUST take its text direction from its own content, so an Arabic reply reads
  correctly in an English-locale app and the reverse.

Rationale: a missing key or a broken Arabic layout is a user-facing defect, not a polish item.

### VI. AI Integration Behind a Domain Boundary, Secrets Never in Source

KlarinBot's answers come from the Gemini API. That dependency MUST be isolated so the rest of
the app does not know which model, SDK or endpoint is in use.

- The domain layer MUST define the chat contract (an interface that takes the conversation and
  returns a reply or a `Failure`). Only one remote datasource in the data layer MAY reference
  the Gemini client, endpoint or model name. Domain and presentation code MUST NOT.
- The model name and generation parameters MUST be defined once, as configuration, not
  repeated in call sites.
- The API key MUST NOT appear in source control, tests, fixtures, documentation, logs, error
  messages or crash reports. It MUST be supplied by configuration kept outside version
  control. Env and key files MUST be listed in `.gitignore`; at most a placeholder example
  file with empty values MAY be tracked.
- A key that is ever committed MUST be treated as leaked and revoked and replaced. Deleting it
  in a later commit is not sufficient.
- A key that is delivered to the app can be extracted from the shipped binary. Shipping a
  client-held key MUST therefore be a recorded decision, and the key MUST be restricted to the
  narrowest scope and quota the provider offers. The single-datasource rule above MUST keep a
  server-side proxy a drop-in replacement.
- Message text and model replies MUST NOT be written to logs in release builds or sent to
  analytics.
- Every provider failure (no connection, timeout, rejected key, rate or quota limit, blocked
  or empty reply) MUST be mapped to a typed `Failure` and shown as a localised, plain message.
  Raw provider error text MUST NOT reach the UI.
- Sending a message MUST have its own `StateStatus` field. The typing indicator MUST be shown
  only while that status is loading, and a failed send MUST NOT discard the text the user
  typed.
- In-flight requests MUST have a timeout and MUST be cancelled when their screen is closed.

Rationale: the model provider, its SDK and its pricing will change, and a leaked key is paid
for by the project; isolating the dependency and keeping secrets out of the repo limits both.

### VII. Authentication and User Data Through Supabase

Supabase is the only provider of accounts, sessions, Google and Apple sign-in, and password
handling for KlarinBot. The app MUST NOT implement its own credential storage or verification.

- The domain layer MUST define the authentication contract (sign in with a provider, sign in
  with username and password, complete account setup, sign out, read the current account
  state), returning a result or a `Failure`. Only one remote datasource in the data layer MAY
  reference the Supabase client. Domain and presentation code MUST NOT.
- The Supabase project URL and its publishable key are public client identifiers that are
  meant to ship inside the app. They MUST still be defined once, as configuration.
- A Supabase secret key (or the older `service_role` key) bypasses row-level security. It
  MUST NOT appear in the app, tests, fixtures, documentation or source control, and MAY be
  used only in server-side components the team controls. If one is ever committed it MUST be
  treated as leaked and rotated.
- Every Supabase table that holds user data MUST have row-level security enabled before the
  app uses it, with policies that limit a person to their own rows.
- A password MUST be sent only to Supabase. It MUST be masked by default and MUST NOT be
  stored, cached, logged, sent to analytics or crash reports, or kept after it is submitted.
- A session restored when the app starts is not guaranteed to be valid. The app MUST NOT
  treat the person as signed in until that is checked, and MUST handle an expired session by
  refreshing it or sending the person to Login.
- Which screen opens MUST be decided in one place from the account state: signed out → Login;
  signed in with setup incomplete → Account Setup; setup complete → Chats. Individual screens
  MUST NOT make this decision themselves.
- Sign-out MUST end the Supabase session and clear user data held on the device.
- Every authentication failure (provider consent cancelled, no connection, wrong credentials,
  username taken, rate limit) MUST be mapped to a typed `Failure`. Cancelling the provider's
  screen MUST NOT show an error. Wrong credentials MUST show one non-specific message that does
  not reveal whether the username exists. Raw Supabase error text MUST NOT reach the UI.
- Each authentication action MUST have its own `StateStatus` field, and its trigger MUST
  ignore repeat taps while it is loading.

Rationale: credentials and sessions are the highest-risk data in the app. Delegating them to
Supabase and isolating its client keeps credential handling out of the codebase and keeps the
provider replaceable and testable.

## Product Context

KlarinBot is a mobile chat assistant. A signed-in user keeps a list of conversations and
chats with an AI model (Gemini). Accounts and sign-in are provided by Supabase. The Figma file
"KlarinBot App UI" is the source of truth for screens and flows.

- **Screens, in flow order:** Splash → Login → Account Setup (first sign-in only) → Chats →
  New Chat → Conversation.
  - Login: "Continue with Google" and "Continue with Apple", and a username-and-password form
    with a Sign In button. Usernames are case-sensitive.
  - Account Setup: shown once, after a person's first Google or Apple sign-in; asks for a
    username and a password.
  - Chats: shows who is signed in, a search field, past conversations grouped under
    Today, Yesterday and Last week with the newest first, a sign-out control and a New Chat
    button.
  - New Chat: suggestion chips grouped by category (Explain, Write & edit, Translate) above
    a message composer.
  - Conversation: a header with the bot name and an online status, a day separator, user
    bubbles on the right, bot bubbles on the left with the bot avatar, a typing indicator,
    and the composer.
- **Account creation.** People create their own account by signing in with Google or Apple
  and then completing Account Setup. No other way to create an account (email, phone, or
  administrator-provisioned accounts) MAY be added without an amendment and a design. The
  Login screen MUST NOT say that sign-up is unavailable.
- **Setup is mandatory.** A signed-in person whose Account Setup is incomplete MUST NOT reach
  Chats; the app MUST return them to Account Setup.
- **Usernames.** Usernames are unique and case-sensitive, and MUST NOT be case-normalised
  before they are sent.
- **Design first.** A screen, flow or control that is not in the Figma file MUST NOT be added
  until it is designed. The one exception: the Google and Apple buttons on Login and the
  Account Setup page MAY be composed from existing design components (text field, primary and
  secondary buttons, logo, lock icon) in the same style until the Figma file includes them,
  and the Figma file MUST then be updated to match what was built.
- **No dead controls.** A control that is in the design but not yet functional (for example
  the microphone, the speaker or the "more" menu) MUST be hidden or visibly disabled, never
  shown as a button that does nothing. When voice input ships, the microphone permission MUST
  be requested at first use, with a localised explanation.

## Code Standards & Constraints

- **Stack.** Flutter on Dart `^3.14.0`. Routing with `auto_route`, state with
  `flutter_bloc`, dependency injection with `get_it` + `injectable`, models with `freezed`,
  networking with `dio`, accounts and sign-in with Supabase (`supabase_flutter`),
  localisation with `easy_localization`, responsive sizing with `flutter_screenutil`. The
  Material import used by the project (`material_ui`) MUST be used consistently.
- **No new dependencies** may be added when the SDK or an existing package already covers the
  need. A genuinely new package MUST be approved before it is added. The Supabase client
  package is approved by this constitution; any other package needed for sign-in is not.
- **Imports.** Project files MUST use relative imports. Packages with a few used names SHOULD
  use `show`.
- **Naming.** `PascalCase` types, `camelCase` members, `snake_case.dart` files, with suffixes
  `_screen`, `_body`, `_list`, `_item`, `_cubit`, `_state`, `_usecase`, `_params`, `_model`,
  `_entity`, `_repo` / `_repo_impl`, `_remote_datasources`.
- **Comments.** Code MUST be named so it needs almost none. A comment is allowed only to
  explain a non-obvious reason (a workaround or platform quirk), never to restate the code.
  Doc comments on obvious members and section banners inside classes MUST NOT be added. The
  only banner allowed is the feature-group banner in `end_points.dart` (`//!==== AUTH ====`).
- **Style.** Early returns MUST be preferred to nested `if`, and `switch` expressions to
  `if/else` chains on enums. Enums MUST carry their own data (`apiKey`, `translationKey`,
  `color`) instead of `switch` statements scattered across widgets. Durations and repeated
  sizes MUST be named constants from the theme or constants files, never magic numbers.
- **Logging.** `print` MUST NOT be used; use the project's logger.
- **Nullability.** `!` MUST NOT be used on API data in widgets unless the surrounding status
  guarantees the value.
- **Performance.** Heavy work (parsing, sorting large lists) MUST stay out of `build`. Lists
  of API data, including message lists, MUST use builder constructors and SHOULD give items
  fixed sizes when known. Network images MUST be shown through `CustomCachedImage`.
  Controllers, focus nodes and animation controllers MUST be disposed.
- **Generated code.** Files produced by `build_runner` or `flutter_gen` (`*.freezed.dart`,
  `*.gr.dart`, `*.config.dart`, `assets.gen.dart`) are tracked in git, MUST NOT be edited by
  hand, and MUST NOT be deleted to "fix" a build.

## Development Workflow & Quality Gates

- **Static analysis.** `dart analyze` (or `flutter analyze`) MUST report no issues for every
  file a change touches before the work is considered done.
- **Code generation.** After changing a `freezed` class, an `injectable` annotation, an
  `@RoutePage`, or the asset folders, the generators (`build_runner`, aliased `drb`) MUST be
  re-run, and `git status` MUST be reviewed afterwards for unintended deletions or unrelated
  rewrites of generated files.
- **UI verification.** A UI change MUST be run on a device or simulator and compared with the
  design. For animation, the end state MUST match the static design exactly.
- **Hot reload.** After Dart or Flutter changes against a running app, a hot reload or hot
  restart MUST be performed to confirm the change applies.
- **Library documentation.** Before writing or changing code that uses a library, framework,
  SDK, CLI or cloud service, current documentation MUST be consulted through Context7. This
  includes API syntax, configuration, version migration, porting code between libraries, and
  library-specific errors. It does not apply to refactors or debugging that do not depend on a
  library API.
- **Secrets check.** Before a change is committed, its diff MUST be checked for API keys,
  tokens and env files, including any Supabase secret or `service_role` key. A change that
  touches the AI integration MUST be reviewed against Principle VI explicitly, and a change
  that touches authentication or Supabase MUST be reviewed against Principle VII explicitly.
- **Definition of done.** A change is done only when: screens follow the screen → body →
  section split with no `_buildX()` methods; repeated UI is one parameterised widget; cubits
  use `SafeEmitter` and states are `freezed` with `StateStatus<T>` fields; there are no
  hard-coded strings, colours or text styles; imports are relative; the analyzer is clean;
  and any `freezed`, `injectable`, `auto_route` or asset changes have had the generators run
  (or the owner has been told to run `drb`).
- **Scope.** A change MUST be limited to the task. Unrelated refactors MUST NOT be bundled in.
  Where this constitution and existing code disagree, new code MUST follow this constitution,
  and existing code MUST NOT be rewritten unless the change asks for it.
- **Review.** Every pull request MUST be checked against each Core Principle. Any deviation
  MUST be called out in the description with its justification.

## Governance

This constitution supersedes ad-hoc conventions and individual preference for this repository.
Where it is silent, existing code in the same feature is the reference to match.

- **Amendments.** Changes are made with the `/speckit-constitution` command, which MUST produce
  an updated Sync Impact Report, and are merged through a pull request that states what changed
  and why. Principle removals or redefinitions MUST include a note on how existing code is
  expected to migrate (or an explicit statement that it is not).
- **Versioning.** The constitution uses semantic versioning. MAJOR: a principle is removed or
  redefined incompatibly. MINOR: a principle or section is added or materially expanded.
  PATCH: wording, clarification or typo fixes with no change in meaning.
- **Compliance review.** Pull request review MUST verify compliance with the Core Principles.
  Complexity that departs from them MUST be justified in writing. A deviation that is
  accepted repeatedly SHOULD become an amendment instead of staying an exception.
- **Runtime guidance.** This document is the single in-repo statement of conventions and
  incorporates the owner's Flutter rules (architecture, widgets, cubits, code style,
  performance, definition of done). If those rules change, this document MUST be amended to
  match. No separate guidance file is maintained.

**Version**: 1.3.0 | **Ratified**: 2026-12-07 | **Last Amended**: 2026-12-07
