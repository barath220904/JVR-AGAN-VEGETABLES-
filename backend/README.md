# JVR Mandi API

FastAPI backend for Owner, Manager, and Worker workflows: authentication, orders, task completion, reports, team management, owner finance/settings, and manual backups.

## Run locally

Use Python 3.11 or newer. From this directory install dependencies, copy `.env.example` to `.env`, set private values in `.env`, then run:

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env and replace the example secrets before starting the API.
uvicorn main:app --env-file .env --reload
```

The `.env` file is for backend configuration and must not be committed. `OWNER_PHONE` must match the Flutter `OWNER_PHONE` dart-define used for Owner registration.

The SQLite database is created as `mandi.db`. Create an owner and one or more managers with unique phone numbers and passwords:

```powershell
$env:USER_NAME = "Owner Name"
$env:USER_PHONE = "9876543210"
$env:USER_PASSWORD = "choose-a-private-password"
$env:USER_ROLE = "owner"
py create_user.py
```

Repeat with `USER_ROLE=manager` for a manager account. Do not use the app's demo password in production. Set `DATABASE_URL` to a managed database URL for deployment.

For first-time Owner registration, configure `OWNER_PHONE` to the approved 10-digit number. `GET /auth/setup-status` reports whether the Owner account exists; `POST /auth/register-owner` creates it once and returns a session. For Owner-created worker logins, configure `WORKER_INITIAL_PASSWORD` before creating a worker with `can_login=true`. Use `POST /workers/{id}/reset-password` to set a worker's password later; passwords must have at least 8 characters. Public worker sign-up at `POST /auth/register` accepts a name, 10-digit phone, and password.

## Routes

All routes use `/api/v1`. Login is `POST /auth/login`; send the returned bearer token to the protected routes. `GET /auth/me` restores the signed-in account, `POST /auth/refresh` rotates the session token, and `POST /auth/logout` revokes it. `GET /orders`, `GET /orders/{id}`, `POST /orders`, `PATCH /order-items/{id}`, `GET /stores`, `GET /reports/day`, `GET /reports/month?month=YYYY-MM`, `GET /stats/day-totals?month=YYYY-MM`, and `GET /stats/worker-totals?month=YYYY-MM` are available to Owner and Manager. Reports return JSON for the existing Day Excel and Month Excel exports; the app can continue to generate `.xlsx` files locally. `DELETE /orders/{id}` is Owner only. Create-order payload matches the Flutter repository (`store_name`, `pack_date`, and `items` with `vegetable`, `kg`, optional `worker_id`).

Team routes: `GET /workers` is available to Owner and Manager so Managers can assign people to orders and show report rows. Owner-only routes are `POST /workers`, `PATCH /workers/{id}`, `DELETE /workers/{id}`, and `POST /workers/{id}/reset-password`. Removal is blocked while a worker has an unpacked item; completed historical items are retained with their worker assignment cleared. Removed login accounts are deactivated and their login phone is anonymized so the number can be reused while historical foreign keys remain valid.

Owner-only finance routes: `GET /finance/summary`, `GET /finance/entries?store_id=`, `POST /finance/entries`, `GET /finance/expenses`, and `POST /finance/expenses`. Manager can read `GET /settings/business` for the More screen; only Owner can update it with `PUT /settings/business`. Finance entries and expenses are append-only. Business phone and GSTIN are validated, and GSTIN is stored uppercase. Owner-only manual backups use `GET /backups` and `POST /backups`; they write a JSON snapshot of the backend tables to `BACKUP_DIR` (default `./backups`) and record success or failure. Configure durable, access-restricted backup storage for deployment; this endpoint does not schedule nightly backups.

Worker routes: `GET /worker/tasks`, `GET /worker/team`, `GET /worker/notifications`, `GET /worker/profile`, and `PATCH /worker/tasks/{item_id}/complete`. Responses are limited to the signed-in worker and coworkers on their assigned orders. Completion is accepted only for the assigned worker and when the pack date is today or earlier. Notifications are calculated from tasks rather than stored. Worker accounts cannot access staff order or report routes. Finance, backups, order cancellation, team changes, and business profile updates are Owner-only; all signed-in roles may read the business name shown in More/Profile.

Workers referenced in orders must exist in the `workers` table and be on duty and not managers. Configure `JWT_SECRET` consistently across API instances, terminate TLS at the deployment edge, and keep credentials out of source control. This starter uses SQLAlchemy `create_all`; it does not migrate an older database. Back up existing data and use a schema migration before deploying changes to an existing database.
