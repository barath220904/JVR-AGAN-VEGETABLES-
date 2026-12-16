# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # Checks that the Alembic migrations work and match the models.
#~ from argparse import Namespace
#~ 
#~ import pytest
#~ from alembic import command
#~ from alembic.config import Config
#~ from sqlalchemy import inspect, text
#~ 
#~ 
#~ # A model changed without a migration fails here.
#~ def test_models_match_migrations(database, alembic_config):
#~     command.check(alembic_config)  # raises if a model changed without a migration
#~ 
#~ 
#~ # The destructive downgrade must be asked for explicitly.
#~ def test_rollback_needs_confirmation(database, alembic_config):
#~     with pytest.raises(RuntimeError, match="delete all data"):
#~         command.downgrade(alembic_config, "base")
#~ 
#~ 
#~ # The schema can be removed and built again.
#~ def test_rollback_and_reapply(database, alembic_config):
#~     from app.database.connection import engine
#~     confirmed = Config(alembic_config.config_file_name, cmd_opts=Namespace(x=["allow_destructive=true"]))
#~     command.downgrade(confirmed, "base")
#~     assert inspect(engine).get_table_names() == ["alembic_version"]
#~     command.upgrade(alembic_config, "head")
#~ 
#~ 
#~ # An older database can be taken over with "alembic stamp" without losing data.
#~ def test_adopting_a_database_created_without_alembic_keeps_rows(database, alembic_config):
#~     from app.database.base import Base
#~     from app.database.connection import engine
#~     with engine.begin() as connection:
#~         connection.execute(text("DROP TABLE alembic_version"))
#~         connection.execute(text("INSERT INTO stores (name, phone) VALUES ('Keep me', '')"))
#~     command.stamp(alembic_config, "001")
#~     command.upgrade(alembic_config, "head")
#~     command.check(alembic_config)
#~     with engine.begin() as connection:
#~         assert connection.execute(text("SELECT count(*) FROM stores WHERE name = 'Keep me'")).scalar() == 1
#~         connection.execute(text("DELETE FROM stores WHERE name = 'Keep me'"))
#~     assert set(Base.metadata.tables) <= set(inspect(engine).get_table_names())
