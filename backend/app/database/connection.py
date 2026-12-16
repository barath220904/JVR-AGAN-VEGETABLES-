# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Database engine and sessions."""
#~ from collections.abc import Iterator
#~ 
#~ from sqlalchemy import create_engine
#~ from sqlalchemy.orm import Session, sessionmaker
#~ 
#~ from app.core.config import get_settings
#~ 
#~ engine = create_engine(get_settings().database_url, pool_pre_ping=True)  # reconnect if PostgreSQL restarted
#~ SessionLocal = sessionmaker(engine, expire_on_commit=False)
#~ 
#~ 
#~ def get_db() -> Iterator[Session]:
#~     with SessionLocal() as db:
#~         yield db
