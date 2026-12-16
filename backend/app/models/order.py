# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ from datetime import date, datetime
#~ 
#~ from sqlalchemy import Date, DateTime, ForeignKey, Index, Integer
#~ from sqlalchemy.orm import Mapped, mapped_column, relationship
#~ 
#~ from app.database.base import Base
#~ from app.models.customer import Store
#~ from app.models.task import OrderItem
#~ from app.utils.helpers import utc_now
#~ 
#~ 
#~ class Order(Base):
#~     __tablename__ = "orders"
#~     __table_args__ = (Index("ix_orders_pack_date", "pack_date"), Index("ix_orders_store_id", "store_id"))
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     number: Mapped[int] = mapped_column(Integer, unique=True, index=True)
#~     store_id: Mapped[int] = mapped_column(ForeignKey("stores.id"))
#~     pack_date: Mapped[date] = mapped_column(Date)
#~     placed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
#~     cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
#~     cancelled_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
#~     store: Mapped[Store] = relationship()
#~     items: Mapped[list[OrderItem]] = relationship(cascade="all, delete-orphan", lazy="selectin")
