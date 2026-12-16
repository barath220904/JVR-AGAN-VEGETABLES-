# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Customers. The app calls them stores."""
#~ from sqlalchemy import Index, String, func
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ 
#~ 
#~ # A shop or mess that places orders.
#~ class Store(Base):
#~     __tablename__ = "stores"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(120), unique=True)
#~     phone: Mapped[str] = mapped_column(String(20), default="")
#~ 
#~ 
#~ # Store names are unique regardless of letter case.
#~ Index("ix_stores_name_ci", func.lower(Store.name), unique=True)
