# Contract: Screens and navigation

**Feature**: `001-social-auth-signup` | Constitution Principles II, IV, V

## Routes

| Route | Path | Screen | Notes |
|---|---|---|---|
| Splash | `/splash` | `SplashScreen` | Exists. Calls `SessionCubit.start()` when its animation ends. |
| Login | `/login` | `LoginScreen` | New. `Routes.login` already exists. |
| Account Setup | `/account-setup` | `AccountSetupScreen` | New. |
| Chats | `/chats` | `ChatsScreen` | Minimum entry only (research R13). |

Navigation happens in one place, a listener on `SessionCubit` at the app root:
`signedOut` → Login, `setupPending` → Account Setup, `ready` → Chats, each with `replaceAll` so
Back never returns to a screen the person has left. Screens never navigate on account changes
themselves. Back on Account Setup calls `AccountSetupCubit.discard()`, which ends the session and
lets the same listener bring Login back.

## Login (`features/auth/presentation/screens/login_screen.dart`)

Visual baseline: Figma node 6:93. Adds two provider buttons; keeps the username field and Sign In.
Order top to bottom: logo and heading, **Continue with Google**, **Continue with Apple**, a
divider with a localised "or", username field, password field (reveal toggle), Sign In.

Widget split: `LoginScreen` (Scaffold, `BlocProvider` through `AutoRouteWrapper`) → `LoginBody` →
`LoginHeader`, `LoginProviderButtons`, `LoginDivider`, `LoginForm`. Provider buttons are one
parameterised widget fed by the `AuthProvider` enum (label key, logo asset).

| State | What the person sees |
|---|---|
| Idle | Both provider buttons, form, Sign In |
| Provider flow open | Tapped button shows a spinner; every other login control ignores taps |
| Cancelled | Back to idle, no message |
| Wrong credentials | One message under the form (`auth.invalid_credentials`) |
| Paused | Message with seconds remaining; Sign In disabled until it ends |
| Offline / other failure | Plain localised message; typed text kept |

## Account Setup (`features/auth/presentation/screens/account_setup_screen.dart`)

Not in Figma yet: composed from the Login frame's text field, primary button, logo and lock icon
(constitution "Design first" exception). Needs the owner's visual approval before it is built,
then the Figma file is updated to match.

Contents: heading "Set up your account", username field with live availability feedback, password
field with reveal toggle, Continue button, Back (discards).

Widget split: `AccountSetupScreen` → `AccountSetupBody` → `AccountSetupHeader`,
`AccountSetupForm`.

| State | What the person sees |
|---|---|
| Typing username | Rule error immediately when the format is broken; availability checked after a short pause |
| Username taken | Message on the username field, text kept |
| Submitting | Continue shows working state and ignores repeat taps |
| Password too short | Message with the minimum on the password field |
| Failure | Plain localised message; page stays; text kept |

## Chats entry (`features/chats/presentation/screens/chats_screen.dart`)

Only "Signed in as @username" and a sign-out control (FR-010). Nothing else from the Chats design
is built here.

## Localisation keys

New `auth` group in both `en-US.json` and `ar-EG.json`: `continue_with_google`,
`continue_with_apple`, `or`, `username`, `password`, `sign_in`, `setup_title`, `setup_subtitle`,
`continue`, `username_taken`, `username_rule`, `password_rule`, `invalid_credentials`,
`too_many_attempts`, `password_rejected`, `signed_in_as`, `sign_out`, `show_password`,
`hide_password`. Failures reuse the existing `failures.*` keys.

## Assets

Google and Apple logos as SVG files exported according to each provider's brand rules, stored in
`lib/core/common/assets/images/`, then `drb` regenerates the asset accessors. Button wording and
logo placement follow each provider's guidelines (spec assumption "Provider branding").

## Accessibility and layout

Every control has a semantic label; touch targets are at least 48 logical pixels; layout uses
directional padding and alignment so it mirrors for right-to-left; Arabic text has no letter
spacing; fields scroll above the keyboard at widths 360-430.
