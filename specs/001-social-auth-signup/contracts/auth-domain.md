# Contract: Authentication domain boundary

**Feature**: `001-social-auth-signup` | Constitution Principle VII

The domain layer defines this contract. Presentation depends on it through use cases; only the
data layer's single remote datasource knows Supabase exists. All results are
`Either<Failure, T>` produced by the repository (datasources throw, repositories translate).

## Repository (`features/auth/domain/repositories/auth_repo.dart`)

| Method | Returns | Behaviour |
|---|---|---|
| `signInWithProvider(AuthProvider)` | `Either<Failure, ProviderSignInOutcome>` | Opens the provider flow. `cancelled` when the person closes it (no failure). `signedIn` once a session exists. |
| `signInWithUsername(username, password)` | `Either<Failure, Unit>` | Signs in through the server-side username function. `InvalidCredentialsFailure` for any wrong or unknown combination; `TooManyAttemptsFailure` when paused. |
| `isUsernameAvailable(username)` | `Either<Failure, bool>` | Requires a signed-in (pending) person. |
| `completeAccountSetup(username, password)` | `Either<Failure, AccountEntity>` | Sets the password, then creates the profile. `UsernameTakenFailure` / `WeakPasswordFailure` as appropriate. Leaves the person pending on any failure. |
| `getAccountState()` | `Either<Failure, AccountState>` | Reads the current session and checks it against the server before answering (never trusts a restored session). |
| `watchAccountState()` | `Stream<Either<Failure, AccountState>>` | Emits when the session starts, ends, or is refreshed or lost. Used by `SessionCubit`. |
| `signOut()` | `Either<Failure, Unit>` | Ends the session and clears user data held on the device. The device is signed out even when the server call fails. |

## Use cases (`features/auth/domain/usecases/`, one class each, `@injectable`)

| Use case | Params | Returns |
|---|---|---|
| `SignInWithProviderUsecase` | `ProviderSignInParams` | `ProviderSignInOutcome` |
| `SignInWithUsernameUsecase` | `UsernameSignInParams` | `Unit` |
| `CheckUsernameAvailableUsecase` | `CheckUsernameParams` | `bool` |
| `CompleteAccountSetupUsecase` | `AccountSetupParams` | `AccountEntity` |
| `GetAccountStateUsecase` | `NoParams` | `AccountState` |
| `WatchAccountStateUsecase` (stream) | `NoParams` | `AccountState` |
| `SignOutUsecase` | `NoParams` | `Unit` |

## Rules for implementers

1. Exactly one file in the repository imports `supabase_flutter`:
   `features/auth/data/datasources/remote_datasources/auth_remote_datasources.dart` (plus its
   interface in the same folder). Config, session-storage and `main.dart` initialisation use a
   separate core config class that does not expose the client to other code.
2. Passwords appear only in params and the call into Supabase. They are not stored, logged,
   included in `toString`, or kept in cubit state.
3. Failure messages are localised keys resolved when the failure is built; raw exception text is
   dropped.
4. No-connection and timeout map to `OfflineFailure`. `RequestCancelledFailure` and
   `ConnectionServerFailure` are never used here (existing `safeEmitWith` swallows both and would
   leave the button spinning).
5. `getAccountState` returns `signedOut` when a restored session cannot be refreshed.

## Cubit contract (what screens may call)

| Cubit | Methods |
|---|---|
| `SessionCubit` | `start()` (once, from splash), `signOut()`; listens to `watchAccountState` and closes the subscription in `close()` |
| `LoginCubit` | `signInWithProvider(AuthProvider)`, `signInWithUsername(username, password)`; both ignore calls while any login action is loading |
| `AccountSetupCubit` | `checkUsername(username)` (debounced with the existing `Debouncer`), `submit(username, password)`, `discard()` |

Cubits hold no `BuildContext`, navigation or toasts. Navigation after success comes from the
app-root listener on `SessionCubit` (research R10); error messages are shown by
`BlocListener`s in the screens.
