# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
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
#~ # Details of the business shown in the app.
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
#~ # One backup attempt: when it ran, whether it worked and which file it made.
#~ class BackupRecordModel(Base):
#~     __tablename__ = "backups"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, index=True)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     outcome: Mapped[str] = mapped_column(String(12))
#~     file_name: Mapped[str] = mapped_column(String(255), default="")
