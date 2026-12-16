# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Database engine and sessions."""
#~ from collections.abc import Iterator
#~ 
#~ from sqlalchemy import create_engine
#~ from sqlalchemy.orm import Session, sessionmaker
#~ 
#~ from app.core.config import get_settings
#~ 
#~ engine = create_engine(get_settings().database_url, pool_pre_ping=True)  # reconnect if PostgreSQL restarted
#~ # Factory for database sessions. expire_on_commit=False keeps objects readable
#~ # after a commit, so they can still be turned into the reply.
#~ SessionLocal = sessionmaker(engine, expire_on_commit=False)
#~ 
#~ 
#~ # Gives each request its own session and closes it when the request finishes.
#~ def get_db() -> Iterator[Session]:
#~     with SessionLocal() as db:
#~         yield db
