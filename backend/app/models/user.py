# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Login accounts, team members and logged-out sessions."""
#~ from datetime import datetime
#~ 
#~ from sqlalchemy import Boolean, DateTime, ForeignKey, String
#~ from sqlalchemy.orm import Mapped, mapped_column
#~ 
#~ from app.database.base import Base
#~ 
#~ 
#~ # A login account with its role: owner, manager or worker.
#~ # password_hash never holds the plain password or PIN.
#~ class User(Base):
#~     __tablename__ = "users"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(100))
#~     phone: Mapped[str] = mapped_column(String(48), unique=True)
#~     password_hash: Mapped[str] = mapped_column(String(255))
#~     role: Mapped[str] = mapped_column(String(12))
#~     active: Mapped[bool] = mapped_column(Boolean, default=True)
#~ 
#~ 
#~ # A team member. user_id links to a User once the person can sign in;
#~ # on_duty controls whether they are offered work and counted in reports.
#~ class Worker(Base):
#~     __tablename__ = "workers"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(100))
#~     phone: Mapped[str] = mapped_column(String(10), unique=True)
#~     work_role: Mapped[str] = mapped_column(String(20), default="loader")
#~     can_login: Mapped[bool] = mapped_column(Boolean, default=True)
#~     on_duty: Mapped[bool] = mapped_column(Boolean, default=True)
#~     is_manager: Mapped[bool] = mapped_column(Boolean, default=False)
#~     user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True, unique=True)
#~ 
#~ 
#~ # Tokens that were logged out before they expired, listed by their unique id.
#~ class RevokedToken(Base):
#~     __tablename__ = "revoked_tokens"
#~     jti: Mapped[str] = mapped_column(String(36), primary_key=True)
#~     expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
