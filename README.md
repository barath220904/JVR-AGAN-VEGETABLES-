# JVR Agan Vegetables â€“ Mandi App (Flutter, Android)

Native Flutter frontend for the Commission Mandi Management System. Normal app runs use
the FastAPI backend in `backend/`; the in-memory repositories are retained for widget tests.

## Run

Start the API using [backend/README.md](backend/README.md), then run Flutter with the API URL:

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=OWNER_PHONE=9876543210
```

`10.0.2.2` reaches the host machine from the Android emulator. For a physical phone,
set `API_BASE_URL` to the development machine's LAN address. Release builds should use HTTPS.
Sign in with accounts created in the backend; credentials are no longer prefilled.

## Roles and navigation

| Role | Bottom nav | Notes |
|------|-----------|-------|
| Owner | Home Â· Orders Â· Reports Â· Finance Â· More | Everything, including making a worker a manager |
| Manager | Home Â· Orders Â· Reports Â· More | Creates orders, assigns workers; no finance, no order cancelling |
| Worker | Home Â· My Tasks Â· Notifications Â· Profile | Own tasks only |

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
    data/                      API client/repositories, AppException, mock test repositories
  features/<feature>/
    models/  data/ (repository interface)  providers/  services/  widgets/  screens/
```

Features: auth, home, orders, reports, finance, workers, notifications, settings,
worker_portal.

* **State**: Provider. Feature providers load through repositories; production repositories
  call `/api/v1`, while widget tests can inject a `MockDatabase`.
* **Tasks** are the vegetable lines of an order: each has a weight, a worker and a packed flag.
  Reminders and worker notifications are worked out from the orders.
* **Money** is a simple account per store ("I gave" / "I got") plus the owner's expenses.
  Orders carry no prices.
* **Excel** reports are written in Dart (`features/reports/services/xlsx_writer.dart`) and
  handed to the Android share sheet.
* **Amounts** are whole rupees (`int`).

## API and data behavior

The API base URL is configurable with `--dart-define=API_BASE_URL=...` and defaults to
the Android emulator host at `http://10.0.2.2:8000/api/v1`. `OWNER_PHONE` must match the
backend configured owner setup number for owner registration. Orders, worker tasks,
reports, finance, business settings, and backup history load from the API after sign-in.
The access token stays in memory, so users sign in again after restarting the app. Reports
generate Excel files locally from API data. Backup requests are handled by the backend.

## Tests

* `test/unit` â€“ formatting, validators, access policy, the demo data totals, sign-in,
  store balances and Excel export.
* `test/widget` â€“ the main flows per role, and a smoke test that opens every screen for every
  role on a normal and a small phone and fails on any layout/build exception.

## Notes

* Material comes from `package:material_ui` (the new import for Flutter 3.50).
* Icons are the design's SVG paths drawn natively (`core/widgets/app_icons.dart`).
* Fonts: Inter through `google_fonts` (downloaded at runtime). Bundle the font files in
  `assets/` if the app must work offline on first launch.
* Building an APK needs the Android SDK (`flutter build apk`); it is not installed on the
  machine this was authored on, so only `flutter analyze` and `flutter test` were run.
* The language switch (English / à®¤à®®à®¿à®´à¯) does not translate the app yet.
