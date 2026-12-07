# Feature Specification: Social Sign-In and Account Setup

**Feature Branch**: `001-social-auth-signup`

**Created**: 2026-12-07

**Status**: Draft

**Revised**: 2026-12-07 - accounts and sign-in are provided by Supabase (owner's decision); see
Assumptions. Revision 3 (2026-12-07): attempt-limit scope (FR-021), verified-email linking
(FR-022) and reserved usernames (FR-023) added after the plan and security review.

**Input**: User description: "the login screen will be in auth feature check the desing https://www.figma.com/design/H14TFknAqqlNiWdjiZD2Hq/KlarinBot-App-UI?node-id=6-93&m=dev using /figma:figma-design-to-code  to create the design and the the changes in the desin that will be login with google and apple so there will be signupwith them after sign up the user will enter user name and password too in another page"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Create an account with Google or Apple (Priority: P1)

A person opens KlarinBot for the first time and reaches the Login screen. They tap
"Continue with Google" or "Continue with Apple", approve access in the provider's own
screen, and are brought back to KlarinBot. Because this is their first time, KlarinBot shows
a separate "Set up your account" page where they choose a username and a password. When they
submit, they enter the app and see their chats list, headed "Signed in as @their-username".

**Why this priority**: Without a way to create an account there is no way into the app, so
this is the smallest slice that delivers value. Every later story depends on it.

**Independent Test**: With a person who has never used the app, tap a provider button,
approve access, choose a valid username and password, and confirm the Chats screen opens
showing the chosen username.

**Acceptance Scenarios**:

1. **Given** a person with no KlarinBot account on the Login screen, **When** they tap
   "Continue with Google" and approve access, **Then** the "Set up your account" page opens
   and the Chats screen is not reachable yet.
2. **Given** the same person on the "Set up your account" page, **When** they enter an
   available username and a valid password and submit, **Then** the account is created and
   the Chats screen opens with "Signed in as @username".
3. **Given** a person with no KlarinBot account, **When** they choose "Continue with Apple"
   and approve access, **Then** they follow the same path as with Google and end on the
   Chats screen.
4. **Given** a person on the "Set up your account" page, **When** they submit a username
   that another user already has, **Then** they see a clear message on the username field,
   stay on the page, and keep what they typed.

---

### User Story 2 - Sign in again as a returning user (Priority: P2)

A person who already has an account opens the app and signs in. They can tap "Continue with
Google" or "Continue with Apple" (the same buttons) and go straight to their chats without
setting anything up again. Alternatively they can type their username and password on the
Login screen.

**Why this priority**: Returning users are the everyday case once accounts exist, but it only
matters after Story 1 works.

**Independent Test**: With an account that finished setup, sign in once with the provider
button and once with username and password, and confirm both reach the Chats screen with
the same chat history.

**Acceptance Scenarios**:

1. **Given** a person whose account setup is complete, **When** they tap the provider button
   they used before and approve access, **Then** the Chats screen opens and no setup page is
   shown.
2. **Given** a person with a completed account, **When** they enter their username and
   password correctly on the Login screen and tap Sign In, **Then** the Chats screen opens.
3. **Given** a person on the Login screen, **When** they enter a wrong username or a wrong
   password, **Then** they see one message saying the username or password is incorrect,
   without saying which one was wrong.
4. **Given** a person who created their account with Google, **When** they tap
   "Continue with Apple" using an Apple account that has the same email address, **Then**
   they reach the Chats screen with the same username and the same chats, and no setup page
   is shown.
5. **Given** a username that exists in a different letter case than typed (for example
   "Ahmed.K" versus "ahmed.k"), **When** the person signs in, **Then** the username is
   treated exactly as typed, because usernames are case-sensitive.

---

### User Story 3 - Finish an interrupted setup (Priority: P3)

A person approves Google or Apple access but closes the app or loses connection before
choosing a username and password. When they return, they are taken back to the "Set up your
account" page rather than into the app, and can finish from there.

**Why this priority**: It protects people from a half-finished account and from reaching
the app without a username, but it only occurs in a minority of sessions.

**Independent Test**: Approve provider access, close the app on the setup page, reopen it,
and confirm the setup page appears again and the Chats screen cannot be reached until the
setup is finished.

**Acceptance Scenarios**:

1. **Given** a person who approved provider access but has not submitted the setup page,
   **When** they reopen the app, **Then** the "Set up your account" page is shown.
2. **Given** a person on the setup page, **When** they tap Back, **Then** they return to the
   Login screen, the half-finished attempt is discarded, and they can start again.

---

### Edge Cases

- A person closes or denies the Google or Apple access screen: they return quietly to the
  Login screen with no error message and can try again.
- The provider or the connection fails during sign-in or during submit: a plain message in
  the person's language explains that sign-in did not complete, the page stays open, and
  they can retry. What they typed is kept.
- The username is too short, too long, or contains characters that are not allowed: the
  field shows which rule was broken before anything is submitted.
- The password is too short: the field shows the minimum length before anything is submitted.
- The person taps the submit button repeatedly: only one account is created and the button
  shows it is working.
- Apple hides the person's real email address: sign-up still works using Apple's private
  address. If the same person later uses Google with their real address, the two addresses
  differ and the result is a separate account.
- The same person uses Google on one occasion and Apple on another with the same email
  address: both belong to one account, with one username and one chat history.
- Five wrong password attempts in a row for the same username: further attempts for that
  username are paused for one minute and the person is told how long to wait.
- The app is used in Arabic or English, left-to-right or right-to-left: every label,
  message and layout on both screens reads correctly in both.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Login screen MUST offer "Continue with Google" and "Continue with Apple"
  in addition to the username sign-in form, in the same visual style as the rest of the app.
- **FR-002**: The Google and Apple buttons MUST work as both sign-up and sign-in: a person
  with no account starts account creation, and a person with an account signs in.
- **FR-003**: After a first-time provider sign-in, the system MUST show a separate
  "Set up your account" page and MUST NOT let the person reach the Chats screen until they
  have submitted it.
- **FR-004**: The "Set up your account" page MUST ask for a username and a password.
- **FR-005**: Usernames MUST be unique across all users and MUST be case-sensitive, as the
  existing design states.
- **FR-006**: The system MUST tell the person, before they can continue, when the chosen
  username is already taken, and MUST keep what they typed.
- **FR-007**: The system MUST check username and password against the rules in Assumptions
  and show the specific rule that was broken next to the field.
- **FR-008**: The password MUST be hidden by default, and the person MUST be able to reveal
  and hide it.
- **FR-009**: The system MUST NOT keep or show a person's password in readable form after
  they submit it.
- **FR-010**: On successful submit, the Chats screen MUST open and show the chosen username
  in "Signed in as @username".
- **FR-011**: The Login screen MUST let a returning person sign in with their username and
  password, and MUST show one non-specific message when either is wrong.
- **FR-012**: A person who has already completed setup and signs in with a provider, including
  a second provider that uses the same email address, MUST go straight to the Chats screen
  without seeing the setup page.
- **FR-013**: A person who has not completed setup MUST be returned to the setup page on
  every sign-in or app start until they finish it.
- **FR-014**: Tapping Back on the setup page MUST return to the Login screen and discard the
  unfinished attempt.
- **FR-015**: Cancelling the provider's access screen MUST return the person to the Login
  screen without an error message.
- **FR-016**: Every failure (no connection, provider problem, rejected credentials) MUST
  show a plain message in the person's language and MUST leave a way to try again.
- **FR-017**: The buttons that start a sign-in or submit MUST show a working state and MUST
  ignore repeat taps until the action finishes.
- **FR-018**: The Login screen MUST NOT state that sign-up is unavailable or that accounts
  are created by an administrator.
- **FR-019**: All text on both screens MUST be available in Arabic and English, and the
  layout MUST mirror correctly for right-to-left reading.
- **FR-020**: Every control MUST have a readable name for screen readers and a touch target
  large enough to tap comfortably.
- **FR-021**: After five wrong password attempts in a row for the same username, the system
  MUST pause further password attempts for that username for one minute and tell the person
  how long to wait. The count resets after a correct sign-in or when the pause ends. Because
  the pause applies to the username, someone can pause a known username for a minute; this is
  accepted.
- **FR-022**: Google and Apple sign-ins MUST be linked into one account only when the provider
  reports the email address as verified. Otherwise the sign-in creates a separate account.
- **FR-023**: Usernames that match a reserved list (`klarin`, `klarinbot`, `admin`, `support`,
  `root`, `system`), compared without regard to letter case, MUST be refused with a clear
  message. All other username checks stay case-sensitive.

### Key Entities *(include if feature involves data)*

- **User Account**: A person's KlarinBot identity. Has a unique, case-sensitive username, a
  password, an email address held behind the scenes, one or more sign-in methods, and a setup
  state of "pending" or "complete".
- **Sign-In Method**: How the person proved who they are, either Google or Apple, together
  with the identifier that provider gives for them. Google and Apple sign-ins that share an
  email address belong to the same account.
- **Pending Setup**: The in-between state after provider approval and before the username and
  password are submitted. It exists until the person finishes or backs out.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new person can go from the Login screen to the Chats screen in under 90
  seconds, including approving access with their provider.
- **SC-002**: At least 90% of new people who approve provider access finish the setup page on
  their first attempt in usability testing.
- **SC-003**: A returning person with a completed account reaches the Chats screen within 10
  seconds of opening the Login screen, using either sign-in method.
- **SC-004**: In 100% of test runs, a person who has not finished setup is shown the setup
  page and never the Chats screen.
- **SC-005**: In 100% of the listed failure scenarios, the person sees a message in their
  language and has a way to continue, with no dead ends.
- **SC-006**: In 100% of test runs, a person who signs in with a second provider using the
  same email address reaches their existing account and chats, with no duplicate account.
- **SC-007**: In both Arabic and English, no text on either screen is cut off or overlaps
  other elements at phone widths from 360 to 430 points.

## Assumptions

- **Scope of accounts.** Self-service sign-up replaces the previous plan in which an
  administrator creates accounts. The constitution was amended to allow this (v1.3.0). Whether
  any administrator-created accounts continue to exist is decided separately.
- **Account service.** Accounts, sign-in with Google and Apple, and passwords are provided by
  Supabase (owner's decision). This settles the open item `TODO(AUTH_BACKEND)`. Google and
  Apple sign-in must be switched on in the Supabase project and set up with each provider
  before the feature can be tried end to end.
- **Returning sign-in.** Because people choose a username and password during setup, the
  Login screen keeps the existing username field from the design and adds a password field
  so they can sign in later without using Google or Apple. If the intention is different,
  this changes Story 2 and FR-011.
- **Username sign-in needs a lookup.** Supabase's password sign-in identifies an account by
  email address or phone number, not by a username. The plan resolves this on the server side:
  a Supabase Edge Function finds the account behind the username and signs the person in, so
  the email address is never typed, sent to the device or shown, and FR-011's single
  non-specific error is preserved.
- **Design.** The visual baseline is the Login frame in the Figma file (node 6:93). The
  Google and Apple buttons and the "Set up your account" page do not exist in the file yet.
  They will be composed from components that do (text field, primary and secondary buttons,
  logo, lock icon) in the same style, and the result needs the owner's approval before it is
  built, in line with the constitution's "design first" rule.
- **Provider branding.** The Google and Apple buttons follow each provider's own rules for
  button wording and logo.
- **Provider availability.** Both options are offered on every platform the app runs on. Any
  platform that cannot offer one of them is handled during planning.
- **Username rules.** 3 to 30 characters using letters, digits, periods and underscores. The
  example "ahmed.k" from the design is valid.
- **Password rules.** At least 8 characters, with no confirmation field because the person can
  reveal what they typed.
- **Email stays behind the scenes.** Every account carries the email address from the person's
  provider (for Apple this may be Apple's private address). KlarinBot never asks the person to
  type it and never shows it. Password sign-in is tied to it.
- **One account per email.** Supabase links Google and Apple sign-ins that share an email
  address into one account automatically, so no extra step is built for merging. Accounts
  with different email addresses stay separate.
- **Setting the password.** Choosing the password right after signing in counts as a recent
  sign-in, so the extra confirmation step that Supabase can require for password changes is
  not expected during setup. That setting is confirmed during planning; it matters for any
  later password change, which is out of scope here.
- **Attempt limits.** Supabase's own per-address limit on sign-in attempts also applies, but
  FR-021 is met by a separate per-username pause kept on the server.
- **Out of scope.** Forgotten-password recovery, changing username or password later,
  deleting an account, migrating any existing accounts, and other sign-in methods such as
  signing up by email or phone.
- **Existing behaviour.** The Chats screen, its sign-out control and the splash screen are
  unchanged by this feature.
