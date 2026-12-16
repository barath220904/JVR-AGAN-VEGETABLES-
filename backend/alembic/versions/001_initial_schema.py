# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """initial schema
#~ 
#~ Matches the tables the app created before Alembic. On such a database do not run
#~ this migration; record it with `alembic stamp 001` instead (see README.md).
#~ 
#~ Revision ID: 001
#~ Revises: 
#~ Create Date: 2026-12-16 11:37:43.025924
#~ """
#~ from alembic import context, op
#~ import sqlalchemy as sa
#~ 
#~ 
#~ revision = '001'
#~ down_revision = None
#~ branch_labels = None
#~ depends_on = None
#~ 
#~ 
#~ # Creates all tables and indexes, parents before the tables that refer to them.
#~ def upgrade() -> None:
#~     op.create_table('backups',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('at', sa.DateTime(timezone=True), nullable=False),
#~     sa.Column('note', sa.String(length=500), nullable=False),
#~     sa.Column('outcome', sa.String(length=12), nullable=False),
#~     sa.Column('file_name', sa.String(length=255), nullable=False),
#~     sa.PrimaryKeyConstraint('id', name=op.f('backups_pkey'))
#~     )
#~     op.create_index(op.f('ix_backups_at'), 'backups', ['at'], unique=False)
#~     op.create_table('business_profile',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('name', sa.String(length=120), nullable=False),
#~     sa.Column('owner_name', sa.String(length=100), nullable=False),
#~     sa.Column('phone', sa.String(length=10), nullable=False),
#~     sa.Column('address', sa.String(length=500), nullable=False),
#~     sa.Column('gstin', sa.String(length=15), nullable=False),
#~     sa.Column('language', sa.String(length=10), nullable=False),
#~     sa.Column('logo_url', sa.String(length=500), nullable=False),
#~     sa.PrimaryKeyConstraint('id', name=op.f('business_profile_pkey'))
#~     )
#~     op.create_table('revoked_tokens',
#~     sa.Column('jti', sa.String(length=36), nullable=False),
#~     sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
#~     sa.PrimaryKeyConstraint('jti', name=op.f('revoked_tokens_pkey'))
#~     )
#~     op.create_table('stores',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('name', sa.String(length=120), nullable=False),
#~     sa.Column('phone', sa.String(length=20), nullable=False),
#~     sa.PrimaryKeyConstraint('id', name=op.f('stores_pkey')),
#~     sa.UniqueConstraint('name', name=op.f('stores_name_key'))
#~     )
#~     op.create_index('ix_stores_name_ci', 'stores', [sa.literal_column('lower(name)')], unique=True)
#~     op.create_table('users',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('name', sa.String(length=100), nullable=False),
#~     sa.Column('phone', sa.String(length=48), nullable=False),
#~     sa.Column('password_hash', sa.String(length=255), nullable=False),
#~     sa.Column('role', sa.String(length=12), nullable=False),
#~     sa.Column('active', sa.Boolean(), nullable=False),
#~     sa.PrimaryKeyConstraint('id', name=op.f('users_pkey')),
#~     sa.UniqueConstraint('phone', name=op.f('users_phone_key'))
#~     )
#~     op.create_table('expenses',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('category', sa.String(length=20), nullable=False),
#~     sa.Column('amount', sa.BigInteger(), nullable=False),
#~     sa.Column('note', sa.String(length=500), nullable=False),
#~     sa.Column('at', sa.DateTime(timezone=True), nullable=False),
#~     sa.Column('created_by', sa.Integer(), nullable=False),
#~     sa.ForeignKeyConstraint(['created_by'], ['users.id'], name=op.f('expenses_created_by_fkey')),
#~     sa.PrimaryKeyConstraint('id', name=op.f('expenses_pkey'))
#~     )
#~     op.create_index(op.f('ix_expenses_at'), 'expenses', ['at'], unique=False)
#~     op.create_table('finance_entries',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('store_id', sa.Integer(), nullable=False),
#~     sa.Column('gave', sa.Boolean(), nullable=False),
#~     sa.Column('amount', sa.BigInteger(), nullable=False),
#~     sa.Column('note', sa.String(length=500), nullable=False),
#~     sa.Column('at', sa.DateTime(timezone=True), nullable=False),
#~     sa.Column('created_by', sa.Integer(), nullable=False),
#~     sa.ForeignKeyConstraint(['created_by'], ['users.id'], name=op.f('finance_entries_created_by_fkey')),
#~     sa.ForeignKeyConstraint(['store_id'], ['stores.id'], name=op.f('finance_entries_store_id_fkey')),
#~     sa.PrimaryKeyConstraint('id', name=op.f('finance_entries_pkey'))
#~     )
#~     op.create_index(op.f('ix_finance_entries_at'), 'finance_entries', ['at'], unique=False)
#~     op.create_index(op.f('ix_finance_entries_store_id'), 'finance_entries', ['store_id'], unique=False)
#~     op.create_table('orders',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('number', sa.Integer(), nullable=False),
#~     sa.Column('store_id', sa.Integer(), nullable=False),
#~     sa.Column('pack_date', sa.Date(), nullable=False),
#~     sa.Column('placed_at', sa.DateTime(timezone=True), nullable=False),
#~     sa.Column('created_by', sa.Integer(), nullable=False),
#~     sa.Column('cancelled_at', sa.DateTime(timezone=True), nullable=True),
#~     sa.Column('cancelled_by', sa.Integer(), nullable=True),
#~     sa.ForeignKeyConstraint(['cancelled_by'], ['users.id'], name=op.f('orders_cancelled_by_fkey')),
#~     sa.ForeignKeyConstraint(['created_by'], ['users.id'], name=op.f('orders_created_by_fkey')),
#~     sa.ForeignKeyConstraint(['store_id'], ['stores.id'], name=op.f('orders_store_id_fkey')),
#~     sa.PrimaryKeyConstraint('id', name=op.f('orders_pkey'))
#~     )
#~     op.create_index(op.f('ix_orders_number'), 'orders', ['number'], unique=True)
#~     op.create_index('ix_orders_pack_date', 'orders', ['pack_date'], unique=False)
#~     op.create_index('ix_orders_store_id', 'orders', ['store_id'], unique=False)
#~     op.create_table('workers',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('name', sa.String(length=100), nullable=False),
#~     sa.Column('phone', sa.String(length=10), nullable=False),
#~     sa.Column('work_role', sa.String(length=20), nullable=False),
#~     sa.Column('can_login', sa.Boolean(), nullable=False),
#~     sa.Column('on_duty', sa.Boolean(), nullable=False),
#~     sa.Column('is_manager', sa.Boolean(), nullable=False),
#~     sa.Column('user_id', sa.Integer(), nullable=True),
#~     sa.ForeignKeyConstraint(['user_id'], ['users.id'], name=op.f('workers_user_id_fkey')),
#~     sa.PrimaryKeyConstraint('id', name=op.f('workers_pkey')),
#~     sa.UniqueConstraint('phone', name=op.f('workers_phone_key')),
#~     sa.UniqueConstraint('user_id', name=op.f('workers_user_id_key'))
#~     )
#~     op.create_table('order_items',
#~     sa.Column('id', sa.Integer(), nullable=False),
#~     sa.Column('order_id', sa.Integer(), nullable=False),
#~     sa.Column('vegetable', sa.String(length=100), nullable=False),
#~     sa.Column('kg', sa.Float(), nullable=False),
#~     sa.Column('worker_id', sa.Integer(), nullable=True),
#~     sa.Column('packed', sa.Boolean(), nullable=False),
#~     sa.Column('packed_at', sa.DateTime(timezone=True), nullable=True),
#~     sa.Column('packed_by', sa.Integer(), nullable=True),
#~     sa.ForeignKeyConstraint(['order_id'], ['orders.id'], name=op.f('order_items_order_id_fkey')),
#~     sa.ForeignKeyConstraint(['packed_by'], ['users.id'], name=op.f('order_items_packed_by_fkey')),
#~     sa.ForeignKeyConstraint(['worker_id'], ['workers.id'], name=op.f('order_items_worker_id_fkey')),
#~     sa.PrimaryKeyConstraint('id', name=op.f('order_items_pkey'))
#~     )
#~     op.create_index('ix_order_items_order_id', 'order_items', ['order_id'], unique=False)
#~     op.create_index('ix_order_items_worker_id', 'order_items', ['worker_id'], unique=False)
#~ 
#~ 
#~ def downgrade() -> None:
#~     # Undoing the first migration drops every table and all data in them.
#~     if context.get_x_argument(as_dictionary=True).get("allow_destructive") != "true":
#~         raise RuntimeError("This would delete all data. Back up first, then pass -x allow_destructive=true")
#~     op.drop_index('ix_order_items_worker_id', table_name='order_items')
#~     op.drop_index('ix_order_items_order_id', table_name='order_items')
#~     op.drop_table('order_items')
#~     op.drop_table('workers')
#~     op.drop_index('ix_orders_store_id', table_name='orders')
#~     op.drop_index('ix_orders_pack_date', table_name='orders')
#~     op.drop_index(op.f('ix_orders_number'), table_name='orders')
#~     op.drop_table('orders')
#~     op.drop_index(op.f('ix_finance_entries_store_id'), table_name='finance_entries')
#~     op.drop_index(op.f('ix_finance_entries_at'), table_name='finance_entries')
#~     op.drop_table('finance_entries')
#~     op.drop_index(op.f('ix_expenses_at'), table_name='expenses')
#~     op.drop_table('expenses')
#~     op.drop_table('users')
#~     op.drop_index('ix_stores_name_ci', table_name='stores')
#~     op.drop_table('stores')
#~     op.drop_table('revoked_tokens')
#~     op.drop_table('business_profile')
#~     op.drop_index(op.f('ix_backups_at'), table_name='backups')
#~     op.drop_table('backups')
