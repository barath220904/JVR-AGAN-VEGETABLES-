# JVR Mandi backend architecture

FastAPI, SQLAlchemy 2 and PostgreSQL, with Alembic migrations. Setup and migration commands are in [README.md](README.md).

## Layout

```text
backend/
├── app/
│   ├── main.py                  Creates the app, startup tasks, error handler
│   ├── core/
│   │   ├── config.py            Settings from environment variables
│   │   ├── security.py          PIN and password hashing, tokens, rate limits
│   │   ├── dependencies.py      Database session, current user, role checks
│   │   └── logging_config.py    Log format and level
│   ├── database/
│   │   ├── base.py              Declarative base and constraint names
│   │   └── connection.py        Engine and sessions
│   ├── models/                  Tables
│   │   ├── user.py              users, workers, revoked_tokens
│   │   ├── customer.py          stores
│   │   ├── order.py             orders
│   │   ├── task.py              order_items (a worker's task is one item)
│   │   ├── finance.py           finance_entries, expenses
│   │   ├── settings.py          business_profile, backups
│   │   └── notification.py      No table: notifications are calculated
│   ├── schemas/                 Request validation and response shapes
│   ├── services/                Business rules and database queries
│   ├── api/
│   │   ├── router.py            Joins all routes under /api/v1
│   │   └── v1/                  Thin route functions
│   └── utils/helpers.py         Dates, times, percentages
├── alembic/                     Migrations
├── tests/
└── main.py                      Old single-file version, commented out
```

## How a request flows

```text
route (api/v1) -> dependencies check the token and role
               -> service applies the rules and queries the models
               -> schema function builds the response
```

Imports only point one way: `utils` and `database/base`, then `models`, `schemas`, `services`, `api`, `main`. Keeping to this avoids circular imports.

- **Routes** declare the path, the input and who may call it. No queries or calculations.
- **Services** take a database session and validated input. They commit, and raise `HTTPException` with the message the app shows.
- **Schemas** hold the Pydantic input models and the `*_json` functions that define each response.

## Where the routes are

| File | Routes | Who |
|---|---|---|
| `auth.py` | `/auth/*` | Public sign-in; `me`, `logout`, `refresh` need a token |
| `orders.py` | `/orders`, `/stores` | Owner, Manager; cancel is Owner |
| `tasks.py` | `/order-items/{id}`, `/worker/tasks*` | Assign: Owner, Manager; tasks: Worker |
| `worker.py` | `/worker/team`, `notifications`, `profile` | Worker |
| `manager.py` | `GET /workers` | Owner, Manager |
| `owner.py` | `/workers` changes, `/settings/business`, `/backups` | Owner; reading settings is any role |
| `finance.py` | `/finance/*` | Owner |
| `reports.py` | `/reports/*`, `/stats/*` | Owner, Manager |

## Roles

| Dependency | Allows |
|---|---|
| `CurrentUser` | Any active, signed-in user |
| `StaffUser` | Owner and Manager |
| `OwnerUser` | Owner |

Worker-only routes use `CurrentUser`; their service calls `get_linked_worker`, which rejects everyone else.

## Errors and logging

- Expected failures are `HTTPException`s with a `detail` message.
- A lost database connection returns `503`.
- `app.*` loggers record sign-in failures, order and team changes, and backup errors. Set `LOG_LEVEL` to change verbosity. Never log passwords, PINs, tokens or phone numbers.

## Adding an API

Example: let the owner and manager rename a store.

1. **Model** (only if the data changes): edit `app/models/`, import any new model in `app/models/__init__.py`, then run `alembic revision --autogenerate -m "..."`, review the file and run `alembic upgrade head`.
2. **Schema**, in `app/schemas/customer.py`:
   ```python
   class StoreRename(BaseModel):
       name: str = Field(min_length=1, max_length=120)
   ```
3. **Service**, in a file under `app/services/`:
   ```python
   def rename_store(db: Session, store_id: int, payload: StoreRename) -> dict:
       store = db.get(Store, store_id)
       if store is None:
           raise HTTPException(status_code=404, detail="Store not found")
       store.name = payload.name.strip()
       db.commit()
       return store_json(store)
   ```
4. **Route**, in `app/api/v1/orders.py`:
   ```python
   @router.patch("/stores/{store_id}")
   def rename_store(store_id: int, payload: StoreRename, db: Db, user: StaffUser):
       return order_service.rename_store(db, store_id, payload)
   ```
   A new route file also needs adding to the list in `app/api/router.py`.
5. **Tests:** add the route to `ROUTES` in `tests/test_permissions.py` (a test fails until you do) and a behaviour test in `tests/test_api.py`.

## Tests

Tests need their own PostgreSQL database. **Its data is erased**, so its name must contain `test`.

```powershell
createdb -U postgres jvr_mandi_test
$env:TEST_DATABASE_URL = "postgresql+psycopg://postgres:YOUR_PASSWORD@localhost:5432/jvr_mandi_test"
pytest
```

| File | Covers |
|---|---|
| `test_unit.py` | Helpers, validation, calculations (no database) |
| `test_api.py` | Main workflows and error cases |
| `test_permissions.py` | Every protected route for each role and without a token |
| `test_migrations.py` | Models match migrations, rollback guard, adopting an existing database |

## Deployment notes

- Start with `uvicorn app.main:app --proxy-headers` behind a TLS proxy.
- Run `alembic upgrade head` as a separate step before starting new code.
- Rate limits are kept in memory, per server process.
