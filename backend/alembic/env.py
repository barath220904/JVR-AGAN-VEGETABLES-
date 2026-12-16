# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # Alembic setup: tells migrations which database and which models to use.
#~ from logging.config import fileConfig
#~ 
#~ from alembic import context
#~ from alembic.script import ScriptDirectory
#~ from sqlalchemy import create_engine, pool
#~ 
#~ from app.core.config import get_settings
#~ from app.database.base import Base
#~ import app.models  # noqa: F401  registers every table
#~ 
#~ if context.config.config_file_name:
#~     fileConfig(context.config.config_file_name, disable_existing_loggers=False)
#~ 
#~ target_metadata = Base.metadata
#~ 
#~ 
#~ def number_revision(_context, _revision, directives) -> None:
#~     """Give new migrations the next number (002, 003, ...) instead of a random ID."""
#~     if directives and getattr(context.config.cmd_opts, "rev_id", None) is None:
#~         head = ScriptDirectory.from_config(context.config).get_current_head()
#~         directives[0].rev_id = f"{int(head or 0) + 1:03d}"
#~ 
#~ 
#~ # Prints the SQL without connecting to the database.
#~ def run_offline() -> None:
#~     context.configure(url=get_settings().database_url, target_metadata=target_metadata,
#~                       literal_binds=True, compare_type=True)
#~     with context.begin_transaction():
#~         context.run_migrations()
#~ 
#~ 
#~ # Applies the migrations to the live database.
#~ def run_online() -> None:
#~     engine = create_engine(get_settings().database_url, poolclass=pool.NullPool)
#~     with engine.connect() as connection:
#~         context.configure(connection=connection, target_metadata=target_metadata, compare_type=True,
#~                           process_revision_directives=number_revision)
#~         with context.begin_transaction():
#~             context.run_migrations()
#~     engine.dispose()
#~ 
#~ 
#~ if context.is_offline_mode():
#~     run_offline()
#~ else:
#~     run_online()
