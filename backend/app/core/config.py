# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Settings read from environment variables (and backend/.env for local runs)."""
#~ import os
#~ from dataclasses import dataclass
#~ from functools import lru_cache
#~ from pathlib import Path
#~ 
#~ from dotenv import load_dotenv
#~ 
#~ # The backend/ folder, two levels above this file. Used to find backend/.env.
#~ BACKEND_DIR = Path(__file__).resolve().parents[2]
#~ 
#~ 
#~ # All configuration in one read-only object, so it cannot change while the server runs.
#~ #
#~ # database_url   - SQLAlchemy connection string for PostgreSQL
#~ # jwt_secret     - private key that signs access tokens
#~ # owner_phone    - 10 digit mobile number of the owner account
#~ # owner_password - owner's password (at least 8 characters)
#~ # owner_name     - display name given to the owner
#~ # backup_dir     - folder where backup files are written
#~ # enable_docs    - whether /docs and /openapi.json are served
#~ # log_level      - Python logging level name, such as INFO
#~ # jwt_algorithm  - token signing method
#~ # token_hours    - how long a sign-in stays valid
#~ @dataclass(frozen=True)
#~ class Settings:
#~     database_url: str
#~     jwt_secret: str
#~     owner_phone: str
#~     owner_password: str
#~     owner_name: str
#~     backup_dir: str
#~     enable_docs: bool
#~     log_level: str
#~     jwt_algorithm: str = "HS256"
#~     token_hours: int = 12
#~ 
#~     def validate_for_api(self) -> None:
#~         """Checks needed to serve requests. Migrations only need the database URL."""
#~         if not self.jwt_secret:
#~             raise RuntimeError("Set JWT_SECRET to a long random value before starting the API")
#~         if len(self.jwt_secret) < 32 or self.jwt_secret.startswith("replace-with"):
#~             raise RuntimeError("JWT_SECRET must be a private random value of at least 32 characters")
#~         if not (self.owner_phone.isdigit() and len(self.owner_phone) == 10) or len(self.owner_password) < 8:
#~             raise RuntimeError("Set OWNER_PHONE (10 digits) and OWNER_PASSWORD (at least 8 characters) before starting the API")
#~ 
#~ 
#~ # Reads the settings once and reuses them for every later call.
#~ # Only DATABASE_URL is required here; the rest is checked by validate_for_api.
#~ @lru_cache
#~ def get_settings() -> Settings:
#~     load_dotenv(BACKEND_DIR / ".env")  # variables already set in the environment win
#~     database_url = os.getenv("DATABASE_URL", "")
#~     if not database_url:
#~         raise RuntimeError("Set DATABASE_URL (see .env.example)")
#~     return Settings(
#~         database_url=database_url,
#~         jwt_secret=os.getenv("JWT_SECRET", ""),
#~         owner_phone=os.getenv("OWNER_PHONE", "").strip(),
#~         owner_password=os.getenv("OWNER_PASSWORD", ""),
#~         owner_name=os.getenv("OWNER_NAME", "Owner").strip() or "Owner",
#~         backup_dir=os.getenv("BACKUP_DIR", "./backups"),
#~         enable_docs=os.getenv("ENABLE_DOCS") == "1",
#~         log_level=os.getenv("LOG_LEVEL", "INFO").upper(),
#~     )
