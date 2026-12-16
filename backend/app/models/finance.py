# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # Money tables. Amounts are whole rupees.
#~ from datetime import datetime
#~ 
#~ from sqlalchemy import BigInteger, Boolean, DateTime, ForeignKey, String
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ from app.utils.helpers import utc_now
#~ 
#~ 
#~ # One payment between the business and a store.
#~ # gave=True means the business gave money or credit; False means it received money.
#~ class FinanceEntryRecord(Base):
#~     __tablename__ = "finance_entries"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     store_id: Mapped[int] = mapped_column(ForeignKey("stores.id"), index=True)
#~     gave: Mapped[bool] = mapped_column(Boolean)
#~     amount: Mapped[int] = mapped_column(BigInteger)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
#~ 
#~ 
#~ # One business cost, grouped by category.
#~ class ExpenseRecord(Base):
#~     __tablename__ = "expenses"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     category: Mapped[str] = mapped_column(String(20))
#~     amount: Mapped[int] = mapped_column(BigInteger)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
