# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """A worker's task is one order item."""
#~ from datetime import datetime
#~ 
#~ from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Index, String
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ 
#~ 
#~ # One vegetable line of an order, which is also one task.
#~ # kg is the weight to pack, worker_id who packs it (empty until assigned),
#~ # and packed_at / packed_by record who finished it and when.
#~ class OrderItem(Base):
#~     __tablename__ = "order_items"
#~     __table_args__ = (Index("ix_order_items_order_id", "order_id"), Index("ix_order_items_worker_id", "worker_id"))
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     order_id: Mapped[int] = mapped_column(ForeignKey("orders.id"))
#~     vegetable: Mapped[str] = mapped_column(String(100))
#~     kg: Mapped[float] = mapped_column(Float)
#~     worker_id: Mapped[int | None] = mapped_column(ForeignKey("workers.id"), nullable=True)
#~     packed: Mapped[bool] = mapped_column(Boolean, default=False)
#~     packed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
#~     packed_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
