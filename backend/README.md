# JVR Mandi API

FastAPI backend for Owner, Manager, and Worker workflows: authentication, orders, task completion, reports, team management, owner finance/settings, and manual backups.

## Run locally

Use Python 3.11 or newer and PostgreSQL. From this directory:

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env: database password, JWT secret, owner phone and password.
createdb -U postgres jvr_mandi
alembic upgrade head
uvicorn app.main:app --reload
```

`.env` is read automatically and must not be committed. URL-encode characters such as `@`, `:`, `/` or `#` in the database password.

`OWNER_PHONE` is the only place the owner's number is configured; the app learns it from `POST /auth/check`, so there is no matching Flutter setting. The owner is defined by `OWNER_PHONE`, `OWNER_PASSWORD` (at least 8 characters) and optional `OWNER_NAME`; the server creates or updates that account at every start and refuses to start without them. Change the password by editing `.env` and restarting.

The code layout, tests and how to add an API are described in [BACKEND_ARCHITECTURE.md](BACKEND_ARCHITECTURE.md). The earlier single-file version, `main.py` in this directory, is commented out and kept for reference.

Sign-in model: the owner signs in with the password from `.env`. Everyone else joins as a worker with `POST /auth/register` (name, phone, and a 4 to 6 digit PIN they choose) and signs in with phone and PIN. Workers the owner adds have no PIN yet and choose one at first sign-in (`POST /auth/set-pin`, only allowed while none is set). If someone forgets, the owner clears it with `POST /workers/{id}/reset-pin`. The owner promotes a worker to manager by editing them (`is_manager`). `POST /auth/check` (phone) returns `owner_login`, `member`, `set_pin`, `disabled` or `unknown` so the app knows what to ask next.

## Database migrations

The app never creates or changes tables itself. Back up before changing a database that holds real data:

```powershell
pg_dump -U postgres -Fc -f jvr_mandi.backup jvr_mandi
```

| Task | Command |
|---|---|
| Apply all migrations | `alembic upgrade head` |
| Show the current version | `alembic current` |
| Show history | `alembic history` |
| Check for model changes without a migration | `alembic check` |
| Create a migration after editing a model | `alembic revision --autogenerate -m "add store address"` |
| Preview the SQL without running it | `alembic upgrade head --sql` |
| Undo the latest migration | `alembic downgrade -1` |

Read every generated migration before applying it. Autogenerate sees a renamed column as a drop plus an add, which loses data, and a new required column needs a `server_default` if the table already has rows.

**A database that already has the tables** (created by the earlier version) must not run the first migration. Record it as applied, then confirm nothing differs:

```powershell
alembic stamp 001
alembic check
```

Undoing the first migration drops every table, so it is refused unless you pass `alembic -x allow_destructive=true downgrade base`.

## Routes

All routes use `/api/v1`. Login is `POST /auth/login` (password only for the owner); send the returned bearer token to the protected routes. `GET /auth/me` restores the signed-in account, `POST /auth/refresh` rotates the session token, and `POST /auth/logout` revokes it. `GET /orders`, `GET /orders/{id}`, `POST /orders`, `PATCH /order-items/{id}`, `GET /stores`, `GET /reports/day`, `GET /reports/month?month=YYYY-MM`, `GET /stats/day-totals?month=YYYY-MM`, and `GET /stats/worker-totals?month=YYYY-MM` are available to Owner and Manager. Reports return JSON for the existing Day Excel and Month Excel exports; the app can continue to generate `.xlsx` files locally. `DELETE /orders/{id}` is Owner only. Create-order payload matches the Flutter repository (`store_name`, `pack_date`, and `items` with `vegetable`, `kg`, optional `worker_id`).

Team routes: `GET /workers` is available to Owner and Manager so Managers can assign people to orders and show report rows. Owner-only routes are `POST /workers`, `PATCH /workers/{id}`, `DELETE /workers/{id}`. Removal is blocked while a worker has an unpacked item; completed historical items are retained with their worker assignment cleared. Removed login accounts are deactivated and their login phone is anonymized so the number can be reused while historical foreign keys remain valid.

Owner-only finance routes: `GET /finance/summary`, `GET /finance/entries?store_id=`, `POST /finance/entries`, `GET /finance/expenses`, and `POST /finance/expenses`. Manager can read `GET /settings/business` for the More screen; only Owner can update it with `PUT /settings/business`. Finance entries and expenses are append-only. Business phone and GSTIN are validated, and GSTIN is stored uppercase. Owner-only manual backups use `GET /backups` and `POST /backups`; they write a JSON snapshot of the backend tables to `BACKUP_DIR` (default `./backups`) and record success or failure. Configure durable, access-restricted backup storage for deployment; this endpoint does not schedule nightly backups.

Worker routes: `GET /worker/tasks`, `GET /worker/team`, `GET /worker/notifications`, `GET /worker/profile`, and `PATCH /worker/tasks/{item_id}/complete`. Responses are limited to the signed-in worker and coworkers on their assigned orders. Completion is accepted only for the assigned worker and when the pack date is today or earlier. Notifications are calculated from tasks rather than stored. Worker accounts cannot access staff order or report routes. Finance, backups, order cancellation, team changes, and business profile updates are Owner-only; all signed-in roles may read the business name shown in More/Profile.

Workers referenced in orders must exist in the `workers` table and be on duty and not managers. Configure `JWT_SECRET` consistently across API instances, terminate TLS at the deployment edge, and keep credentials out of source control. Schema changes go through Alembic migrations.

Safety rules: `JWT_SECRET` must be at least 32 random characters (the server refuses to start otherwise). Wrong owner passwords are limited to 5 per phone and address per 5 minutes, and 30 per phone per 30 minutes; checking numbers and joining are limited per address. Limits live in memory and reset on restart. Behind a proxy, start uvicorn with `--proxy-headers` so addresses are real. The interactive docs are off unless `ENABLE_DOCS=1`. A packed item cannot be reassigned, and a worker with unpacked items cannot be made a manager. Release builds of the app only talk to `https` addresses.
