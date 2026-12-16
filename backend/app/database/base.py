# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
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
#~ # Parent class of every table model.
#~ class Base(DeclarativeBase):
#~     metadata = MetaData(naming_convention=NAMING_CONVENTION)
