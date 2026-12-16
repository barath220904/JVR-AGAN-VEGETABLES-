# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Business profile and backup history."""
#~ from datetime import datetime
#~ 
#~ from sqlalchemy import DateTime, String
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ from app.utils.helpers import utc_now
#~ 
#~ 
#~ class BusinessProfileRecord(Base):
#~     __tablename__ = "business_profile"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(120), default="JVR Agan Vegetables")
#~     owner_name: Mapped[str] = mapped_column(String(100), default="")
#~     phone: Mapped[str] = mapped_column(String(10), default="")
#~     address: Mapped[str] = mapped_column(String(500), default="")
#~     gstin: Mapped[str] = mapped_column(String(15), default="")
#~     language: Mapped[str] = mapped_column(String(10), default="english")
#~     logo_url: Mapped[str] = mapped_column(String(500), default="")
#~ 
#~ 
#~ class BackupRecordModel(Base):
#~     __tablename__ = "backups"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     outcome: Mapped[str] = mapped_column(String(12))
#~     file_name: Mapped[str] = mapped_column(String(255), default="")
