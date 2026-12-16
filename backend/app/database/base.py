# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """SQLAlchemy declarative base shared by every model."""
#~ from sqlalchemy import MetaData
#~ from sqlalchemy.orm import DeclarativeBase
#~ 
#~ # Matches PostgreSQL's default names, so databases created before Alembic line up with the migrations.
#~ NAMING_CONVENTION = {
#~     "pk": "%(table_name)s_pkey",
#~     "fk": "%(table_name)s_%(column_0_name)s_fkey",
#~     "uq": "%(table_name)s_%(column_0_name)s_key",
#~     "ix": "ix_%(column_0_label)s",
#~ }
#~ 
#~ 
#~ class Base(DeclarativeBase):
#~     metadata = MetaData(naming_convention=NAMING_CONVENTION)
