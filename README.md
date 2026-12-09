# JVR Agan Vegetables – Mandi App (Flutter, Android)

Native Flutter frontend for the Commission Mandi Management System, built from
`design/JVR Agan Vegetables - Mandi App V1.html`. No WebView, no backend: all data
comes from an in-memory mock layer that is ready to be swapped for FastAPI.

## Run

```
flutter pub get
flutter run            # Android device / emulator
flutter analyze
flutter test
```

Demo login (prefilled): mobile `98765 43210`, password `mandi1234`. Pick **Owner**,
**Manager** or **Worker** on the login screen to sign in as that role.
Long-press the version text on the login screen to toggle "simulate offline" and
see the error / retry states.

## Roles and navigation

| Role | Bottom nav | Notes |
|------|-----------|-------|
| Owner (admin) | Home · Orders · Finance · More | Everything, including recording payments |
| Manager | Home · Orders · Tasks · More | Screens limited by the permissions the owner sets (Role Permissions); view-only finance |
| Worker | Home · My Tasks · Notifications · Profile | Own tasks only |

`AccessPolicy` (`features/auth/services/access_policy.dart`) is the single place that
decides who may open which route. The router redirect uses it, and widgets use it to
hide actions.

## Architecture

```
lib/
  app.dart, main.dart          providers + MaterialApp.router
  core/
    theme/                     colours, text styles, Material 3 theme (design tokens)
    utils/                     Money (Indian grouping), AppDates, AppClock, Validators
    widgets/                   reusable UI: cards, buttons, inputs, badges, states, app bars
    router/                    Routes, GoRouter (shell + root routes + redirect), RoleNav
    state/                     RepoNotifier (loading / ready / error + change stream)
    data/                      AppException, DevTools, mock/ (MockDatabase + repositories)
  features/<feature>/
    models/  data/ (repository interface)  providers/  services/  widgets/  screens/
```

Features: auth, dashboard, orders, finance, workers, tasks, notifications, settings,
worker_portal.

* **State**: Provider. Each provider extends `RepoNotifier`, loads through a repository
  and refreshes when the repository reports a change.
* **Money rules** live in pure Dart: `FinanceCalculator`, `DashboardStats`,
  `TaskService`, `ActivityFeed`, `OrderText`. Widgets only display results.
  Sales and collections are separate; customer receivables and supplier payables are
  separate; partial payments are supported; a payment cannot exceed the balance.
* **Amounts** are whole rupees (`int`). Convert at the API boundary if the backend uses paise or decimals.

## FastAPI integration points

1. Implement each repository interface in `features/*/data/*_repository.dart`
   (`AuthRepository`, `OrderRepository`, `FinanceRepository`, `WorkforceRepository`,
   `NotificationRepository`, `SettingsRepository`) with HTTP calls.
2. In `lib/app.dart` replace the `Mock*Repository(_db)` constructors with the API ones.
3. Throw `AppException` subclasses (`NetworkException`, `AuthException`, …) from the
   repositories; the screens already show loading, empty, error and retry states for them.
4. `AppClock.useRealTime = true` switches from the fixed demo date (8 Dec 2026) to the device clock.
5. Replace the repository `changes` stream with whatever refresh trigger you prefer
   (polling, push, or an explicit refresh after each mutation).
6. Settings screens that persist data (`saveProfile`, `saveUser`, `saveManagerPermissions`,
   notification toggles, `backUpNow`) already go through `SettingsRepository`.

## Tests

* `test/unit` – money formatting, validators, access policy, finance calculator and the
  mock finance flow (partial payments, payable vs receivable separation).
* `test/widget` – login validation, role navigation, worker blocked from finance,
  record-payment flow, and a smoke test that opens every screen for every role and fails
  on any layout/build exception.

## Notes

* Material comes from `package:material_ui` (the new import for Flutter 3.50).
* Icons are the design's SVG paths drawn natively (`core/widgets/app_icons.dart`).
* Fonts: Inter through `google_fonts` (downloaded at runtime). Bundle the font files in
  `assets/` if the app must work offline on first launch.
* Building an APK needs the Android SDK (`flutter build apk`); it is not installed on the
  machine this was authored on, so only `flutter analyze` and `flutter test` were run.
