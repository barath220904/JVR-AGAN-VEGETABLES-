# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Tests run against a separate PostgreSQL database named in TEST_DATABASE_URL.
#~ 
#~ Its contents are erased, so the database name must contain "test".
#~ """
#~ import os
#~ import tempfile
#~ from datetime import date
#~ 
#~ import pytest
#~ from sqlalchemy.engine import make_url
#~ 
#~ TEST_URL = os.getenv("TEST_DATABASE_URL", "")
#~ if TEST_URL and "test" not in (make_url(TEST_URL).database or ""):
#~     raise pytest.UsageError("TEST_DATABASE_URL must name a test database: its data is erased")
#~ 
#~ # Set before the app is imported, so values from backend/.env are never used here.
#~ OWNER = {"phone": "9000000000", "password": "test-owner-password"}
#~ os.environ.update(
#~     DATABASE_URL=TEST_URL or "postgresql+psycopg://unset@localhost:1/unit_tests_only",
#~     JWT_SECRET="test-secret-" + "x" * 32, OWNER_PHONE=OWNER["phone"], OWNER_PASSWORD=OWNER["password"],
#~     OWNER_NAME="Owner", BACKUP_DIR=tempfile.mkdtemp(), ENABLE_DOCS="0", LOG_LEVEL="WARNING")
#~ 
#~ 
#~ # Alembic settings pointed at the test database, built once per test run.
#~ # Prepares the test database schema once for the whole run.
#~ # A test HTTP client on a clean database.
#~ @pytest.fixture(scope="session")
#~ def alembic_config():
#~     from alembic.config import Config
#~     from app.core.config import BACKEND_DIR
#~     return Config(str(BACKEND_DIR / "alembic.ini"))
#~ 
#~ 
#~ @pytest.fixture(scope="session")
#~ def database(alembic_config):
#~     if not TEST_URL:
#~         pytest.fail("Set TEST_DATABASE_URL to run database tests (see BACKEND_ARCHITECTURE.md)")
#~     from alembic import command
#~     command.upgrade(alembic_config, "head")
#~ 
#~ 
#~ @pytest.fixture
#~ def client(database):
#~     from fastapi.testclient import TestClient
#~     from sqlalchemy import text
#~ 
#~     from app.core.security import HITS
#~     from app.database.base import Base
#~     from app.database.connection import engine
#~     from app.main import app
#~ 
#~     with engine.begin() as connection:
#~         tables = ", ".join(table.name for table in Base.metadata.sorted_tables)
#~         connection.execute(text(f"TRUNCATE {tables} RESTART IDENTITY CASCADE"))
#~     HITS.clear()
#~     with TestClient(app) as test_client:  # startup creates the owner
#~         yield test_client
#~ 
#~ 
#~ # Builds the Authorization header for a token.
#~ def bearer(token: str) -> dict:
#~     return {"Authorization": f"Bearer {token}"}
#~ 
#~ 
#~ # Signs in one user of each role and returns their headers.
#~ # A sample order ready for tests that need one.
#~ @pytest.fixture
#~ def people(client):
#~     """Signed-in headers for each role."""
#~     owner = bearer(client.post("/api/v1/auth/login", json=OWNER).json()["token"])
#~     worker = client.post("/api/v1/auth/register", json={"name": "Ravi", "phone": "9000000001", "pin": "1234"}).json()
#~     client.post("/api/v1/workers", json={"name": "Meena", "phone": "9000000002", "is_manager": True}, headers=owner)
#~     manager = client.post("/api/v1/auth/set-pin", json={"phone": "9000000002", "pin": "5678"}).json()
#~     return {"owner": owner, "manager": bearer(manager["token"]), "worker": bearer(worker["token"]),
#~             "worker_id": worker["user"]["worker_id"]}
#~ 
#~ 
#~ @pytest.fixture
#~ def order(client, people):
#~     body = {"store_name": "Anna Stores", "pack_date": date.today().isoformat(),
#~             "items": [{"vegetable": "Onion", "kg": 5.5, "worker_id": people["worker_id"]}]}
#~     response = client.post("/api/v1/orders", json=body, headers=people["owner"])
#~     assert response.status_code == 201, response.text
#~     return response.json()
