# JVR Agan Vegetables – Mandi App (Flutter, Android)

Native Flutter frontend for the Commission Mandi Management System, built from
`sample frontend/JVR Agan Vegetables - Mandi App V1.html`. No WebView, no backend: all data
comes from an in-memory mock layer that is ready to be swapped for FastAPI.

## Run

```
flutter pub get
flutter run            # Android device / emulator
flutter analyze
flutter test
```

Demo sign-in (password `mandi1234`). The account decides the role:

| Role | Mobile number |
|------|---------------|
| Owner (prefilled) | `98765 43210` |
| Manager (Suresh K) | `98402 33445` |
| Worker (Selvi) | `99444 55210` |

Any other number can be registered with **Create account** and starts as a worker.
Long-press the version text on the login screen to toggle "simulate offline" and
see the error / retry states.

## Roles and navigation

| Role | Bottom nav | Notes |
|------|-----------|-------|
| Owner | Home · Orders · Reports · Finance · More | Everything, including making a worker a manager |
| Manager | Home · Orders · Reports · More | Creates orders, assigns workers; no finance, no order cancelling |
| Worker | Home · My Tasks · Notifications · Profile | Own tasks only |

`AccessPolicy` (`features/auth/services/access_policy.dart`) is the single place that
decides who may open which route.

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

Features: auth, home, orders, reports, finance, workers, notifications, settings,
worker_portal.

* **State**: Provider. Each provider extends `RepoNotifier`, loads through a repository
  and refreshes when the repository reports a change.
* **Tasks** are the vegetable lines of an order: each has a weight, a worker and a packed flag.
  Reminders and worker notifications are worked out from the orders.
* **Money** is a simple account per store ("I gave" / "I got") plus the owner's expenses.
  Orders carry no prices.
* **Excel** reports are written in Dart (`features/reports/services/xlsx_writer.dart`) and
  handed to the Android share sheet.
* **Amounts** are whole rupees (`int`).

## FastAPI integration points

1. Implement each repository interface in `features/*/data/*_repository.dart`
   (`AuthRepository`, `OrderRepository`, `FinanceRepository`, `WorkforceRepository`,
   `SettingsRepository`) with HTTP calls.
2. In `lib/app.dart` replace the `Mock*Repository(_db)` constructors with the API ones.
3. Throw `AppException` subclasses (`NetworkException`, `AuthException`, …) from the
   repositories; the screens already show loading, empty, error and retry states for them.
4. `AppClock.useRealTime = true` switches from the fixed demo date (8 Dec 2026) to the device clock.
5. Replace the repository `changes` stream with whatever refresh trigger you prefer.

## Tests

* `test/unit` – formatting, validators, access policy, the demo data totals, sign-in,
  store balances and Excel export.
* `test/widget` – the main flows per role, and a smoke test that opens every screen for every
  role on a normal and a small phone and fails on any layout/build exception.

## Notes

* Material comes from `package:material_ui` (the new import for Flutter 3.50).
* Icons are the design's SVG paths drawn natively (`core/widgets/app_icons.dart`).
* Fonts: Inter through `google_fonts` (downloaded at runtime). Bundle the font files in
  `assets/` if the app must work offline on first launch.
* Building an APK needs the Android SDK (`flutter build apk`); it is not installed on the
  machine this was authored on, so only `flutter analyze` and `flutter test` were run.
* The language switch (English / தமிழ்) does not translate the app yet.
