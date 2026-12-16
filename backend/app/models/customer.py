# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Customers. The app calls them stores."""
#~ from sqlalchemy import Index, String, func
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ 
#~ 
#~ class Store(Base):
#~     __tablename__ = "stores"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(120), unique=True)
#~     phone: Mapped[str] = mapped_column(String(20), default="")
#~ 
#~ 
#~ # Store names are unique regardless of letter case.
#~ Index("ix_stores_name_ci", func.lower(Store.name), unique=True)
