# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
# To switch it back on, remove that prefix from each line, for example:
#   python -c "p='main.py';t=open(p,encoding='utf-8').read().split('\n');open(p,'w',encoding='utf-8').write('\n'.join(l[3:] if l.startswith('#~ ') else l for l in t[4:]))"

#~ """Order API for the JVR mandi app. Run with: uvicorn main:app --reload"""
#~ from datetime import date, datetime, timedelta, timezone
#~ import json
#~ import os
#~ from pathlib import Path
#~ from typing import Annotated
#~ from uuid import uuid4
#~ 
#~ import jwt
#~ from fastapi import APIRouter, Depends, FastAPI, HTTPException, Request, status
#~ from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
#~ from pydantic import BaseModel, Field, field_validator
#~ from pwdlib import PasswordHash
#~ from sqlalchemy.exc import IntegrityError
#~ from sqlalchemy import event, text
#~ from sqlalchemy import Boolean, Date, DateTime, Float, ForeignKey, Integer, String, create_engine, func, select
#~ from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, relationship, sessionmaker
#~ 
#~ # India has no daylight saving, so a fixed offset avoids needing the tz database (missing on Windows).
#~ IST = timezone(timedelta(hours=5, minutes=30), "IST")
#~ DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./mandi.db")
#~ JWT_SECRET = os.getenv("JWT_SECRET")
#~ if not JWT_SECRET:
#~     raise RuntimeError("Set JWT_SECRET to a long random value before starting the API")
#~ if len(JWT_SECRET) < 32 or JWT_SECRET.startswith("replace-with"):
#~     raise RuntimeError("JWT_SECRET must be a private random value of at least 32 characters")
#~ JWT_ALGORITHM = "HS256"
#~ engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {})
#~ 
#~ 
#~ if DATABASE_URL.startswith("sqlite"):
#~     @event.listens_for(engine, "connect")
#~     def sqlite_pragmas(connection, _record):
#~         cursor = connection.cursor()
#~         cursor.execute("PRAGMA foreign_keys=ON")   # SQLite ignores foreign keys unless asked
#~         cursor.execute("PRAGMA journal_mode=WAL")  # readers do not block the writer
#~         cursor.execute("PRAGMA busy_timeout=5000")
#~         cursor.close()
#~ 
#~ 
#~ SessionLocal = sessionmaker(engine, expire_on_commit=False)
#~ password_hash = PasswordHash.recommended()
#~ bearer = HTTPBearer()
#~ # The interactive API docs list every route, so they stay off unless ENABLE_DOCS=1 (development only).
#~ _docs = os.getenv("ENABLE_DOCS") == "1"
#~ app = FastAPI(title="JVR Mandi Orders API", version="1.0.0",
#~               docs_url="/docs" if _docs else None, redoc_url=None, openapi_url="/openapi.json" if _docs else None)
#~ router = APIRouter(prefix="/api/v1")
#~ 
#~ 
#~ class Base(DeclarativeBase):
#~     pass
#~ 
#~ 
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
#~ class Store(Base):
#~     __tablename__ = "stores"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     name: Mapped[str] = mapped_column(String(120), unique=True)
#~     phone: Mapped[str] = mapped_column(String(20), default="")
#~ 
#~ 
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
#~ class Order(Base):
#~     __tablename__ = "orders"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     number: Mapped[int] = mapped_column(Integer, unique=True, index=True)
#~     store_id: Mapped[int] = mapped_column(ForeignKey("stores.id"))
#~     pack_date: Mapped[date] = mapped_column(Date)
#~     placed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
#~     cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
#~     cancelled_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
#~     store: Mapped[Store] = relationship()
#~     items: Mapped[list["OrderItem"]] = relationship(cascade="all, delete-orphan", lazy="selectin")
#~ 
#~ 
#~ class OrderItem(Base):
#~     __tablename__ = "order_items"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     order_id: Mapped[int] = mapped_column(ForeignKey("orders.id"))
#~     vegetable: Mapped[str] = mapped_column(String(100))
#~     kg: Mapped[float] = mapped_column(Float)
#~     worker_id: Mapped[int | None] = mapped_column(ForeignKey("workers.id"), nullable=True)
#~     packed: Mapped[bool] = mapped_column(Boolean, default=False)
#~     packed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
#~     packed_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
#~ 
#~ 
#~ class RevokedToken(Base):
#~     __tablename__ = "revoked_tokens"
#~     jti: Mapped[str] = mapped_column(String(36), primary_key=True)
#~     expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
#~ 
#~ 
#~ class FinanceEntryRecord(Base):
#~     __tablename__ = "finance_entries"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     store_id: Mapped[int] = mapped_column(ForeignKey("stores.id"), index=True)
#~     gave: Mapped[bool] = mapped_column(Boolean)
#~     amount: Mapped[int] = mapped_column(Integer)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
#~ 
#~ 
#~ class ExpenseRecord(Base):
#~     __tablename__ = "expenses"
#~     id: Mapped[int] = mapped_column(primary_key=True)
#~     category: Mapped[str] = mapped_column(String(20))
#~     amount: Mapped[int] = mapped_column(Integer)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
#~     created_by: Mapped[int] = mapped_column(ForeignKey("users.id"))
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
#~     at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
#~     note: Mapped[str] = mapped_column(String(500), default="")
#~     outcome: Mapped[str] = mapped_column(String(12))
#~     file_name: Mapped[str] = mapped_column(String(255), default="")
#~ 
#~ 
#~ Base.metadata.create_all(engine)
#~ 
#~ 
#~ def ensure_owner() -> None:
#~     """The owner is defined by OWNER_PHONE and OWNER_PASSWORD in the server settings, not by anything typed in the app."""
#~     phone, password = os.getenv("OWNER_PHONE", "").strip(), os.getenv("OWNER_PASSWORD", "")
#~     if not (phone.isdigit() and len(phone) == 10) or len(password) < 8:
#~         raise RuntimeError("Set OWNER_PHONE (10 digits) and OWNER_PASSWORD (at least 8 characters) before starting the API")
#~     name = os.getenv("OWNER_NAME", "Owner").strip() or "Owner"
#~     with SessionLocal() as db:
#~         user = db.scalar(select(User).where(User.phone == phone))
#~         if user is None:
#~             user = User(name=name, phone=phone, password_hash=password_hash.hash(password), role="owner")
#~             db.add(user)
#~         else:
#~             if user.role != "owner" and db.scalar(select(Worker.id).where(Worker.user_id == user.id)) is not None:
#~                 raise RuntimeError("OWNER_PHONE already belongs to a worker. Remove that worker first or choose another number")
#~             user.role, user.active = "owner", True
#~             if not user.password_hash or not password_hash.verify(password, user.password_hash):
#~                 user.password_hash = password_hash.hash(password)
#~         db.flush()
#~         # Only one owner: if OWNER_PHONE was changed, the old owner account stops working.
#~         for other in db.scalars(select(User).where(User.role == "owner", User.id != user.id)).all():
#~             other.active = False
#~             other.role = "worker"
#~         profile = db.get(BusinessProfileRecord, 1)
#~         if profile is None:
#~             db.add(BusinessProfileRecord(id=1, name="JVR Agan Vegetables", owner_name=user.name))
#~         db.commit()
#~ 
#~ 
#~ ensure_owner()
#~ 
#~ # create_all never changes a table that already exists, so indexes are added separately.
#~ EXTRA_INDEXES = [
#~     "CREATE UNIQUE INDEX IF NOT EXISTS ix_stores_name_ci ON stores (lower(name))",
#~     "CREATE INDEX IF NOT EXISTS ix_orders_pack_date ON orders (pack_date)",
#~     "CREATE INDEX IF NOT EXISTS ix_orders_store_id ON orders (store_id)",
#~     "CREATE INDEX IF NOT EXISTS ix_order_items_order_id ON order_items (order_id)",
#~     "CREATE INDEX IF NOT EXISTS ix_order_items_worker_id ON order_items (worker_id)",
#~ ]
#~ for statement in EXTRA_INDEXES:
#~     try:
#~         with engine.begin() as connection:
#~             connection.execute(text(statement))
#~     except Exception as exc:  # for example two stores that differ only by case in old data
#~         print(f"Skipped index ({exc.__class__.__name__}): {statement}")
#~ 
#~ 
#~ def get_db():
#~     with SessionLocal() as db:
#~         yield db
#~ 
#~ 
#~ Db = Annotated[Session, Depends(get_db)]
#~ 
#~ 
#~ class Login(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     password: str = ""
#~ 
#~ 
#~ class SetPin(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     pin: str = Field(pattern=r"^\d{4,6}$")
#~ 
#~ 
#~ class PhoneCheck(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~ 
#~ 
#~ class WorkerRegistration(BaseModel):
#~     name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     pin: str = Field(pattern=r"^\d{4,6}$")
#~ 
#~     @field_validator("name")
#~     @classmethod
#~     def clean_name(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Name cannot be blank")
#~         return value
#~ 
#~ 
#~ class WorkerInput(BaseModel):
#~     name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     work_role: str = Field(default="loader", pattern=r"^(loader|weigher|sorter|driver|packer)$")
#~     can_login: bool = True
#~     on_duty: bool = True
#~     is_manager: bool = False
#~ 
#~     @field_validator("name")
#~     @classmethod
#~     def clean_name(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Name cannot be blank")
#~         return value
#~ 
#~ 
#~ class MoneyEntryInput(BaseModel):
#~     store_id: int
#~     gave: bool
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ class ExpenseInput(BaseModel):
#~     category: str = Field(pattern=r"^(wages|diesel|transport|rent|packing|food|other)$")
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ class BusinessProfileInput(BaseModel):
#~     name: str = Field(min_length=1, max_length=120)
#~     owner_name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(default="", pattern=r"^(\d{10})?$")
#~     address: str = Field(default="", max_length=500)
#~     gstin: str = Field(default="", pattern=r"^([A-Za-z0-9]{15})?$")
#~     language: str = Field(default="english", pattern=r"^(english|tamil)$")
#~ 
#~     @field_validator("name", "owner_name")
#~     @classmethod
#~     def clean_required_text(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("This field cannot be blank")
#~         return value
#~ 
#~     @field_validator("gstin")
#~     @classmethod
#~     def normalize_gstin(cls, value: str) -> str:
#~         value = value.strip().upper()
#~         if value and (len(value) != 15 or not value.isalnum()):
#~             raise ValueError("GSTIN must contain 15 letters or digits")
#~         return value
#~ 
#~ 
#~ class BackupInput(BaseModel):
#~     note: str = Field(default="Manual backup", max_length=500)
#~ 
#~ 
#~ class NewItem(BaseModel):
#~     vegetable: str = Field(min_length=1, max_length=100)
#~     kg: float = Field(gt=0, le=100000, allow_inf_nan=False)
#~     worker_id: int | None = None
#~ 
#~     @field_validator("vegetable")
#~     @classmethod
#~     def trim_vegetable(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Vegetable cannot be blank")
#~         return value
#~ 
#~ 
#~ class NewOrder(BaseModel):
#~     store_name: str = Field(min_length=1, max_length=120)
#~     pack_date: date
#~     items: list[NewItem] = Field(min_length=1)
#~ 
#~     @field_validator("store_name")
#~     @classmethod
#~     def trim_store(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Store name cannot be blank")
#~         return value
#~ 
#~ 
#~ class WorkerAssignment(BaseModel):
#~     worker_id: int | None
#~ 
#~ 
#~ def current_user(credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)], db: Db) -> User:
#~     try:
#~         data = jwt.decode(credentials.credentials, JWT_SECRET, algorithms=[JWT_ALGORITHM])
#~         user = db.get(User, int(data["sub"]))
#~     except (jwt.PyJWTError, KeyError, ValueError):
#~         raise HTTPException(status_code=401, detail="Invalid or expired token")
#~     if data.get("jti") and db.get(RevokedToken, data["jti"]) is not None:
#~         raise HTTPException(status_code=401, detail="Session has been logged out")
#~     if user is None or not user.active or user.role not in {"owner", "manager", "worker"}:
#~         raise HTTPException(status_code=403, detail="Account is not active")
#~     return user
#~ 
#~ 
#~ CurrentUser = Annotated[User, Depends(current_user)]
#~ 
#~ 
#~ def require_staff(user: CurrentUser) -> User:
#~     if user.role not in {"owner", "manager"}:
#~         raise HTTPException(status_code=403, detail="Owner or manager access required")
#~     return user
#~ 
#~ 
#~ StaffUser = Annotated[User, Depends(require_staff)]
#~ 
#~ 
#~ def require_owner(user: StaffUser) -> User:
#~     if user.role != "owner":
#~         raise HTTPException(status_code=403, detail="Only the owner can cancel orders")
#~     return user
#~ 
#~ 
#~ OwnerUser = Annotated[User, Depends(require_owner)]
#~ 
#~ 
#~ def order_json(order: Order) -> dict:
#~     return {"id": order.id, "number": str(order.number), "store_id": order.store_id,
#~             "store_name": order.store.name, "pack_date": order.pack_date.isoformat(),
#~             "placed_at": iso_datetime(order.placed_at),
#~             "items": [{"id": i.id, "vegetable": i.vegetable, "kg": i.kg,
#~                        "worker_id": i.worker_id, "packed": i.packed} for i in order.items]}
#~ 
#~ 
#~ def iso_datetime(value: datetime) -> str:
#~     if value.tzinfo is None:
#~         value = value.replace(tzinfo=timezone.utc)
#~     return value.astimezone(timezone.utc).isoformat()
#~ 
#~ 
#~ HITS: dict[str, list[datetime]] = {}
#~ 
#~ 
#~ def too_many(key: str, limit: int, window: timedelta, record: bool = True) -> bool:
#~     """In-memory sliding window (resets on restart; use a shared store if you run several servers)."""
#~     now = datetime.now(timezone.utc)
#~     recent = [t for t in HITS.get(key, []) if now - t < window]
#~     if len(recent) >= limit:
#~         HITS[key] = recent
#~         return True
#~     if record:
#~         recent.append(now)
#~     HITS[key] = recent
#~     if len(HITS) > 10000:  # keep memory bounded
#~         for k in [k for k, v in HITS.items() if not v or now - v[-1] > timedelta(hours=1)]:
#~             HITS.pop(k, None)
#~     return False
#~ 
#~ 
#~ def client_ip(request: Request) -> str:
#~     # Behind a proxy, start uvicorn with --proxy-headers so this is the real client address.
#~     return request.client.host if request.client else "unknown"
#~ 
#~ 
#~ def throttle(request: Request, action: str, limit: int, window: timedelta) -> None:
#~     if too_many(f"{action}:{client_ip(request)}", limit, window):
#~         raise HTTPException(status_code=429, detail="Too many requests. Try again in a few minutes.")
#~ 
#~ 
#~ def owner_phone() -> str:
#~     return os.getenv("OWNER_PHONE", "").strip()
#~ 
#~ 
#~ def session_for(user: User, db: Session) -> dict:
#~     token = jwt.encode({"sub": str(user.id), "jti": str(uuid4()), "exp": datetime.now(timezone.utc) + timedelta(hours=12)}, JWT_SECRET, algorithm=JWT_ALGORITHM)
#~     worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
#~     return {"token": token, "user": {"id": user.id, "name": user.name, "phone": user.phone,
#~                                       "role": user.role, "worker_id": worker.id if worker else None}}
#~ 
#~ 
#~ @router.post("/auth/check")
#~ def check_phone(payload: PhoneCheck, db: Db, request: Request):
#~     throttle(request, "check", 30, timedelta(minutes=1))
#~     """Tells the app what to ask next. The owner number lives only in the server's OWNER_PHONE setting."""
#~     if payload.phone == owner_phone():
#~         return {"status": "owner_login"}
#~     user = db.scalar(select(User).where(User.phone == payload.phone))
#~     if user is None and db.scalar(select(Worker.id).where(Worker.phone == payload.phone)) is None:
#~         return {"status": "unknown"}
#~     if user is None or not user.active:
#~         return {"status": "disabled"}
#~     return {"status": "member" if user.password_hash else "set_pin"}
#~ 
#~ 
#~ @router.post("/auth/login")
#~ def login(payload: Login, db: Db, request: Request):
#~     ip = client_ip(request)
#~     # Wrong passwords are counted per phone and address (so a stranger cannot lock the owner out)
#~     # and per phone overall (so a spread-out guessing attack still stops).
#~     if too_many(f"fail:{payload.phone}:{ip}", 5, timedelta(minutes=5), record=False) or \
#~             too_many(f"fail:{payload.phone}", 30, timedelta(minutes=30), record=False):
#~         raise HTTPException(status_code=429, detail="Too many wrong attempts. Try again in a few minutes.")
#~     throttle(request, "login", 60, timedelta(minutes=1))
#~     user = db.scalar(select(User).where(User.phone == payload.phone, User.active.is_(True)))
#~     if user is None:
#~         raise HTTPException(status_code=401, detail="This number is not registered. Join first.")
#~     if not user.password_hash:
#~         raise HTTPException(status_code=409, detail="Set your PIN first")
#~     if not payload.password or not password_hash.verify(payload.password, user.password_hash):
#~         too_many(f"fail:{payload.phone}:{ip}", 5, timedelta(minutes=5))
#~         too_many(f"fail:{payload.phone}", 30, timedelta(minutes=30))
#~         raise HTTPException(status_code=401, detail="Wrong password" if user.role == "owner" else "Wrong PIN")
#~     HITS.pop(f"fail:{payload.phone}:{ip}", None)
#~     return session_for(user, db)
#~ 
#~ 
#~ @router.post("/auth/set-pin")
#~ def set_pin(payload: SetPin, db: Db, request: Request):
#~     """First sign-in for accounts the owner created: the person chooses their own PIN. Not allowed once a PIN exists."""
#~     throttle(request, "set-pin", 10, timedelta(hours=1))
#~     user = db.scalar(select(User).where(User.phone == payload.phone, User.active.is_(True)))
#~     if user is None or user.role == "owner":
#~         raise HTTPException(status_code=404, detail="This number is not registered. Join first.")
#~     if user.password_hash:
#~         raise HTTPException(status_code=409, detail="A PIN is already set. Ask the owner to reset it.")
#~     user.password_hash = password_hash.hash(payload.pin)
#~     db.commit()
#~     return session_for(user, db)
#~ 
#~ 
#~ @router.post("/auth/register", status_code=status.HTTP_201_CREATED)
#~ def register_worker(payload: WorkerRegistration, db: Db, request: Request):
#~     throttle(request, "join", 10, timedelta(hours=1))
#~     """Anyone whose number is not the owner's joins as a worker with a PIN they choose; the owner can promote them later."""
#~     if payload.phone == owner_phone():
#~         raise HTTPException(status_code=409, detail="This number is reserved for the owner account")
#~     if db.scalar(select(User).where(User.phone == payload.phone)) or db.scalar(select(Worker).where(Worker.phone == payload.phone)):
#~         raise HTTPException(status_code=409, detail="This number has already joined. Please sign in.")
#~     worker = Worker(name=payload.name.strip(), phone=payload.phone, can_login=True, on_duty=True)
#~     db.add(worker)
#~     db.flush()
#~     user = User(name=worker.name, phone=payload.phone, password_hash=password_hash.hash(payload.pin), role="worker")
#~     db.add(user)
#~     db.flush()
#~     worker.user_id = user.id
#~     try:
#~         db.commit()
#~     except IntegrityError:
#~         db.rollback()
#~         raise HTTPException(status_code=409, detail="This number has already joined. Please sign in.")
#~     return session_for(user, db)
#~ 
#~ 
#~ @router.get("/auth/me")
#~ def me(db: Db, user: CurrentUser):
#~     worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
#~     return {"id": user.id, "name": user.name, "phone": user.phone, "role": user.role,
#~             "worker_id": worker.id if worker else None}
#~ 
#~ 
#~ @router.post("/auth/logout", status_code=status.HTTP_204_NO_CONTENT)
#~ def logout(credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)], db: Db, user: CurrentUser):
#~     data = jwt.decode(credentials.credentials, JWT_SECRET, algorithms=[JWT_ALGORITHM])
#~     jti = data.get("jti")
#~     if jti:
#~         db.merge(RevokedToken(jti=jti, expires_at=datetime.fromtimestamp(data["exp"], timezone.utc)))
#~         # Tokens past their expiry are rejected anyway, so their revocation rows can go.
#~         for stale in db.scalars(select(RevokedToken).where(RevokedToken.expires_at < datetime.now(timezone.utc))).all():
#~             db.delete(stale)
#~         db.commit()
#~ 
#~ 
#~ @router.post("/auth/refresh")
#~ def refresh_session(credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer)], db: Db, user: CurrentUser):
#~     data = jwt.decode(credentials.credentials, JWT_SECRET, algorithms=[JWT_ALGORITHM])
#~     old_jti = data.get("jti")
#~     if old_jti:
#~         db.merge(RevokedToken(jti=old_jti, expires_at=datetime.fromtimestamp(data["exp"], timezone.utc)))
#~     new_expiry = datetime.now(timezone.utc) + timedelta(hours=12)
#~     token = jwt.encode({"sub": str(user.id), "jti": str(uuid4()), "exp": new_expiry}, JWT_SECRET, algorithm=JWT_ALGORITHM)
#~     db.commit()
#~     worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
#~     return {"token": token, "user": {"id": user.id, "name": user.name, "phone": user.phone,
#~                                       "role": user.role, "worker_id": worker.id if worker else None}}
#~ 
#~ 
#~ @router.get("/orders")
#~ def list_orders(db: Db, user: StaffUser):
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None)).order_by(Order.pack_date, Order.number.desc())).all()
#~     return [order_json(order) for order in orders]
#~ 
#~ 
#~ @router.get("/orders/{order_id}")
#~ def get_order(order_id: int, db: Db, user: StaffUser):
#~     order = db.scalar(select(Order).where(Order.id == order_id, Order.cancelled_at.is_(None)))
#~     if order is None:
#~         raise HTTPException(status_code=404, detail="Order not found")
#~     return order_json(order)
#~ 
#~ 
#~ @router.post("/orders", status_code=status.HTTP_201_CREATED)
#~ def create_order(payload: NewOrder, db: Db, user: StaffUser):
#~     today = datetime.now(IST).date()
#~     if payload.pack_date < today:
#~         raise HTTPException(status_code=422, detail="Pack date cannot be in the past")
#~     if payload.pack_date > today + timedelta(days=366):
#~         raise HTTPException(status_code=422, detail="Pack date is too far ahead")
#~     names = [item.vegetable.casefold() for item in payload.items]
#~     if len(names) != len(set(names)):
#~         raise HTTPException(status_code=422, detail="Vegetables must be unique within an order")
#~     for item in payload.items:
#~         if item.worker_id is not None:
#~             worker = db.get(Worker, item.worker_id)
#~             if worker is None or not worker.on_duty or worker.is_manager:
#~                 raise HTTPException(status_code=422, detail="Choose an on-duty, non-manager worker")
#~     key = payload.store_name.casefold()
#~     store = db.scalar(select(Store).where(func.lower(Store.name) == key))
#~     if store is None:
#~         store = Store(name=payload.store_name)
#~         db.add(store)
#~         db.flush()
#~     for attempt in range(5):
#~         number = (db.scalar(select(Order.number).order_by(Order.number.desc()).limit(1)) or 2484) + 1
#~         order = Order(number=number, store_id=store.id, pack_date=payload.pack_date, created_by=user.id,
#~                       items=[OrderItem(vegetable=i.vegetable, kg=i.kg, worker_id=i.worker_id, packed=False) for i in payload.items])
#~         db.add(order)
#~         try:
#~             db.commit()
#~             break
#~         except IntegrityError:
#~             # Another phone took this order number first, or the store was just added: try again.
#~             db.rollback()
#~             store = db.scalar(select(Store).where(func.lower(Store.name) == key))
#~             if store is None:
#~                 store = Store(name=payload.store_name)
#~                 db.add(store)
#~                 db.flush()
#~             if attempt == 4:
#~                 raise HTTPException(status_code=409, detail="Could not save the order. Please try again.")
#~     db.refresh(order)
#~     return order_json(order)
#~ 
#~ 
#~ @router.patch("/order-items/{item_id}")
#~ def assign_worker(item_id: int, payload: WorkerAssignment, db: Db, user: StaffUser):
#~     item = db.get(OrderItem, item_id)
#~     if item is None or db.get(Order, item.order_id).cancelled_at is not None:
#~         raise HTTPException(status_code=404, detail="Order item not found")
#~     if item.packed:
#~         raise HTTPException(status_code=409, detail="This item is already packed, so its worker cannot change")
#~     if payload.worker_id is not None:
#~         worker = db.get(Worker, payload.worker_id)
#~         if worker is None or not worker.on_duty or worker.is_manager:
#~             raise HTTPException(status_code=422, detail="Choose an on-duty, non-manager worker")
#~     item.worker_id = payload.worker_id
#~     db.commit()
#~     return {"id": item.id, "worker_id": item.worker_id}
#~ 
#~ 
#~ @router.delete("/orders/{order_id}", status_code=status.HTTP_204_NO_CONTENT)
#~ def cancel_order(order_id: int, db: Db, user: OwnerUser):
#~     order = db.scalar(select(Order).where(Order.id == order_id, Order.cancelled_at.is_(None)))
#~     if order is None:
#~         raise HTTPException(status_code=404, detail="Order not found")
#~     order.cancelled_at = datetime.now(timezone.utc)
#~     order.cancelled_by = user.id
#~     db.commit()
#~ 
#~ 
#~ @router.get("/stores")
#~ def list_stores(db: Db, user: StaffUser):
#~     return [{"id": s.id, "name": s.name, "phone": s.phone} for s in db.scalars(select(Store).order_by(Store.name)).all()]
#~ 
#~ 
#~ def finance_entry_json(entry: FinanceEntryRecord, balance: int) -> dict:
#~     return {"id": entry.id, "store_id": str(entry.store_id), "gave": entry.gave,
#~             "amount": entry.amount, "note": entry.note, "at": iso_datetime(entry.at), "balance_after": balance}
#~ 
#~ 
#~ @router.get("/finance/entries")
#~ def finance_entries(db: Db, user: OwnerUser, store_id: int | None = None):
#~     query = select(FinanceEntryRecord).order_by(FinanceEntryRecord.at, FinanceEntryRecord.id)
#~     if store_id is not None:
#~         query = query.where(FinanceEntryRecord.store_id == store_id)
#~     entries = db.scalars(query).all()
#~     balances: dict[int, int] = {}
#~     rows = []
#~     for entry in entries:
#~         balance = balances.get(entry.store_id, 0) + (entry.amount if entry.gave else -entry.amount)
#~         balances[entry.store_id] = balance
#~         rows.append(finance_entry_json(entry, balance))
#~     return list(reversed(rows))
#~ 
#~ 
#~ @router.post("/finance/entries", status_code=status.HTTP_201_CREATED)
#~ def add_finance_entry(payload: MoneyEntryInput, db: Db, user: OwnerUser):
#~     if db.get(Store, payload.store_id) is None:
#~         raise HTTPException(status_code=404, detail="Store not found")
#~     entry = FinanceEntryRecord(store_id=payload.store_id, gave=payload.gave, amount=payload.amount,
#~                                note=payload.note.strip(), created_by=user.id)
#~     db.add(entry)
#~     db.commit()
#~     db.refresh(entry)
#~     all_entries = db.scalars(select(FinanceEntryRecord).where(FinanceEntryRecord.store_id == payload.store_id)
#~                              .order_by(FinanceEntryRecord.at, FinanceEntryRecord.id)).all()
#~     current = sum(e.amount if e.gave else -e.amount for e in all_entries)
#~     return finance_entry_json(entry, current)
#~ 
#~ 
#~ @router.get("/finance/summary")
#~ def finance_summary(db: Db, user: OwnerUser):
#~     stores = db.scalars(select(Store).order_by(Store.name)).all()
#~     entries = db.scalars(select(FinanceEntryRecord)).all()
#~     balances = {store.id: 0 for store in stores}
#~     for entry in entries:
#~         balances[entry.store_id] = balances.get(entry.store_id, 0) + (entry.amount if entry.gave else -entry.amount)
#~     rows = [{"store_id": str(store.id), "store_name": store.name, "balance": balances[store.id]} for store in stores]
#~     return {"will_get": sum(max(row["balance"], 0) for row in rows),
#~             "will_give": sum(max(-row["balance"], 0) for row in rows),
#~             "stores": rows}
#~ 
#~ 
#~ @router.get("/finance/expenses")
#~ def finance_expenses(db: Db, user: OwnerUser):
#~     rows = db.scalars(select(ExpenseRecord).order_by(ExpenseRecord.at.desc(), ExpenseRecord.id.desc())).all()
#~     return [{"id": item.id, "category": item.category, "amount": item.amount, "note": item.note,
#~              "at": iso_datetime(item.at)} for item in rows]
#~ 
#~ 
#~ @router.post("/finance/expenses", status_code=status.HTTP_201_CREATED)
#~ def add_finance_expense(payload: ExpenseInput, db: Db, user: OwnerUser):
#~     expense = ExpenseRecord(category=payload.category, amount=payload.amount, note=payload.note.strip(), created_by=user.id)
#~     db.add(expense)
#~     db.commit()
#~     db.refresh(expense)
#~     return {"id": expense.id, "category": expense.category, "amount": expense.amount,
#~             "note": expense.note, "at": iso_datetime(expense.at)}
#~ 
#~ 
#~ def get_business_profile(db: Session, owner: User) -> BusinessProfileRecord:
#~     profile = db.get(BusinessProfileRecord, 1)
#~     if profile is None:
#~         actual_owner = db.scalar(select(User).where(User.role == "owner", User.active.is_(True)))
#~         profile = BusinessProfileRecord(id=1, name="JVR Agan Vegetables", owner_name=actual_owner.name if actual_owner else owner.name)
#~         db.add(profile)
#~         db.commit()
#~         db.refresh(profile)
#~     return profile
#~ 
#~ 
#~ def business_profile_json(profile: BusinessProfileRecord) -> dict:
#~     return {"name": profile.name, "owner_name": profile.owner_name, "phone": profile.phone,
#~             "address": profile.address, "gstin": profile.gstin, "language": profile.language,
#~             "logo_url": profile.logo_url}
#~ 
#~ 
#~ @router.get("/settings/business")
#~ def get_business_settings(db: Db, user: CurrentUser):
#~     return business_profile_json(get_business_profile(db, user))
#~ 
#~ 
#~ @router.put("/settings/business")
#~ def update_business_settings(payload: BusinessProfileInput, db: Db, user: OwnerUser):
#~     profile = get_business_profile(db, user)
#~     profile.name = payload.name.strip()
#~     profile.owner_name = payload.owner_name.strip()
#~     profile.phone = payload.phone
#~     profile.address = payload.address.strip()
#~     profile.gstin = payload.gstin.upper()
#~     profile.language = payload.language
#~     owner_account = db.get(User, user.id)
#~     if owner_account:
#~         owner_account.name = profile.owner_name
#~     db.commit()
#~     return business_profile_json(profile)
#~ 
#~ 
#~ def backup_json_value(value):
#~     if isinstance(value, datetime):
#~         return iso_datetime(value)
#~     if isinstance(value, date):
#~         return value.isoformat()
#~     return value
#~ 
#~ 
#~ def backup_json(db: Session) -> dict:
#~     snapshot = {}
#~     for table in Base.metadata.sorted_tables:
#~         rows = db.execute(select(table)).mappings().all()
#~         snapshot[table.name] = [{key: backup_json_value(value) for key, value in row.items()} for row in rows]
#~     return {"created_at": datetime.now(timezone.utc).isoformat(), "tables": snapshot}
#~ 
#~ 
#~ def backup_record_json(record: BackupRecordModel) -> dict:
#~     return {"id": record.id, "at": iso_datetime(record.at), "note": record.note,
#~             "outcome": record.outcome, "file_name": record.file_name}
#~ 
#~ 
#~ @router.get("/backups")
#~ def list_backups(db: Db, user: OwnerUser):
#~     rows = db.scalars(select(BackupRecordModel).order_by(BackupRecordModel.at.desc(), BackupRecordModel.id.desc()).limit(5)).all()
#~     return [backup_record_json(row) for row in rows]
#~ 
#~ 
#~ @router.post("/backups", status_code=status.HTTP_201_CREATED)
#~ def run_backup(db: Db, user: OwnerUser, payload: BackupInput | None = None):
#~     now = datetime.now(timezone.utc)
#~     filename = f"mandi-backup-{now.strftime('%Y%m%d-%H%M%S')}.json"
#~     note = payload.note.strip() if payload else "Manual backup"
#~     record = BackupRecordModel(at=now, note=note or "Manual backup", outcome="failed")
#~     db.add(record)
#~     db.flush()
#~     try:
#~         directory = Path(os.getenv("BACKUP_DIR", "./backups"))
#~         directory.mkdir(parents=True, exist_ok=True)
#~         path = directory / filename
#~         path.write_text(json.dumps(backup_json(db), ensure_ascii=False, indent=2, default=str), encoding="utf-8")
#~         record.outcome = "success"
#~         record.file_name = filename
#~         record.note = f"{record.note} · {path.stat().st_size} bytes"
#~         db.commit()
#~         db.refresh(record)
#~         return backup_record_json(record)
#~     except Exception as exc:
#~         record.outcome = "failed"
#~         record.note = f"Backup failed: {type(exc).__name__}"
#~         db.commit()
#~         raise HTTPException(status_code=500, detail=record.note)
#~ 
#~ 
#~ def worker_json(worker: Worker) -> dict:
#~     return {"id": str(worker.id), "name": worker.name, "phone": worker.phone, "role": worker.work_role,
#~             "can_login": worker.can_login, "on_duty": worker.on_duty, "is_manager": worker.is_manager}
#~ 
#~ 
#~ def sync_worker_login(db: Session, worker: Worker, role: str) -> None:
#~     user = db.get(User, worker.user_id) if worker.user_id is not None else None
#~     if user is None:
#~         user = db.scalar(select(User).where(User.phone == worker.phone))
#~     if not worker.can_login:
#~         if user:
#~             user.active = False
#~             worker.user_id = user.id
#~         return
#~     if user is None:
#~         user = User(name=worker.name, phone=worker.phone, password_hash="", role=role)
#~         db.add(user)
#~         db.flush()
#~     else:
#~         user.name = worker.name
#~         user.phone = worker.phone
#~         user.role = role
#~         user.active = True
#~     worker.user_id = user.id
#~ 
#~ 
#~ @router.get("/workers")
#~ def list_workers(db: Db, user: StaffUser):
#~     return [worker_json(w) for w in db.scalars(select(Worker).order_by(Worker.is_manager.desc(), Worker.name)).all()]
#~ 
#~ 
#~ @router.post("/workers", status_code=status.HTTP_201_CREATED)
#~ def create_worker(payload: WorkerInput, db: Db, user: OwnerUser):
#~     if payload.phone == owner_phone():
#~         raise HTTPException(status_code=409, detail="This number is reserved for the owner account")
#~     if db.scalar(select(Worker).where(Worker.phone == payload.phone)) or db.scalar(select(User).where(User.phone == payload.phone)):
#~         raise HTTPException(status_code=409, detail="This mobile number is already in use")
#~     worker = Worker(name=payload.name.strip(), phone=payload.phone, work_role=payload.work_role,
#~                     can_login=payload.can_login, on_duty=payload.on_duty, is_manager=payload.is_manager)
#~     db.add(worker)
#~     db.flush()
#~     sync_worker_login(db, worker, "manager" if worker.is_manager else "worker")
#~     db.commit()
#~     db.refresh(worker)
#~     return worker_json(worker)
#~ 
#~ 
#~ @router.patch("/workers/{worker_id}")
#~ def update_worker(worker_id: int, payload: WorkerInput, db: Db, user: OwnerUser):
#~     worker = db.get(Worker, worker_id)
#~     if worker is None:
#~         raise HTTPException(status_code=404, detail="Worker not found")
#~     if payload.phone == owner_phone():
#~         raise HTTPException(status_code=409, detail="This number is reserved for the owner account")
#~     if payload.is_manager and not worker.is_manager:
#~         open_item = db.scalar(select(OrderItem.id).join(Order).where(
#~             OrderItem.worker_id == worker_id, OrderItem.packed.is_(False), Order.cancelled_at.is_(None)).limit(1))
#~         if open_item is not None:
#~             raise HTTPException(status_code=409, detail="Give their unpacked items to another worker before making them a manager")
#~     duplicate = db.scalar(select(Worker).where(Worker.phone == payload.phone, Worker.id != worker_id))
#~     duplicate_user = db.scalar(select(User).where(User.phone == payload.phone, User.id != worker.user_id))
#~     if duplicate or duplicate_user:
#~         raise HTTPException(status_code=409, detail="This mobile number is already in use")
#~     worker.name, worker.phone, worker.work_role = payload.name.strip(), payload.phone, payload.work_role
#~     worker.can_login, worker.on_duty, worker.is_manager = payload.can_login, payload.on_duty, payload.is_manager
#~     sync_worker_login(db, worker, "manager" if worker.is_manager else "worker")
#~     db.commit()
#~     db.refresh(worker)
#~     return worker_json(worker)
#~ 
#~ 
#~ @router.delete("/workers/{worker_id}", status_code=status.HTTP_204_NO_CONTENT)
#~ def delete_worker(worker_id: int, db: Db, user: OwnerUser):
#~     worker = db.get(Worker, worker_id)
#~     if worker is None:
#~         raise HTTPException(status_code=404, detail="Worker not found")
#~     open_item = db.scalar(select(OrderItem.id).join(Order).where(OrderItem.worker_id == worker_id, OrderItem.packed.is_(False), Order.cancelled_at.is_(None)).limit(1))
#~     if open_item is not None:
#~         raise HTTPException(status_code=409, detail="Give their unpacked orders to another worker first")
#~     for item in db.scalars(select(OrderItem).where(OrderItem.worker_id == worker_id)).all():
#~         item.worker_id = None
#~     if worker.user_id:
#~         account = db.get(User, worker.user_id)
#~         if account:
#~             # Keep the account row for historical created_by/packed_by foreign keys.
#~             account.active = False
#~             account.role = "worker"
#~             account.phone = f"removed-{uuid4().hex}"
#~     db.delete(worker)
#~     db.commit()
#~ 
#~ 
#~ @router.post("/workers/{worker_id}/reset-pin")
#~ def reset_worker_pin(worker_id: int, db: Db, user: OwnerUser):
#~     """Forgot PIN: clears it so the person chooses a new one the next time they sign in."""
#~     worker = db.get(Worker, worker_id)
#~     account = db.get(User, worker.user_id) if worker is not None and worker.user_id else None
#~     if account is None or account.role == "owner":
#~         raise HTTPException(status_code=404, detail="This person has no login")
#~     account.password_hash = ""
#~     db.commit()
#~     return {"message": "PIN cleared"}
#~ 
#~ 
#~ def get_linked_worker(user: User, db: Session) -> Worker:
#~     worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
#~     if user.role != "worker" or worker is None or not worker.can_login or worker.is_manager:
#~         raise HTTPException(status_code=403, detail="Worker account required")
#~     return worker
#~ 
#~ 
#~ @router.get("/worker/tasks")
#~ def worker_tasks(db: Db, user: CurrentUser):
#~     worker = get_linked_worker(user, db)
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.items.any(OrderItem.worker_id == worker.id))
#~                         .order_by(Order.pack_date, Order.number)).all()
#~     name_by_id = {w.id: w.name for w in db.scalars(select(Worker)).all()}
#~     return [{"id": str(item.id), "order_id": str(order.id), "order_number": str(order.number),
#~              "store_name": order.store.name, "pack_date": order.pack_date.isoformat(), "placed_at": iso_datetime(order.placed_at),
#~              "vegetable": item.vegetable, "kg": item.kg, "packed": item.packed,
#~              "worker_id": str(worker.id), "items_on_order": [{"id": str(other.id), "vegetable": other.vegetable,
#~                 "kg": other.kg, "worker_id": str(other.worker_id) if other.worker_id else None,
#~                 "worker_name": name_by_id.get(other.worker_id), "packed": other.packed} for other in order.items]}
#~             for order in orders for item in order.items if item.worker_id == worker.id]
#~ 
#~ 
#~ @router.get("/worker/team")
#~ def worker_team(db: Db, user: CurrentUser):
#~     worker = get_linked_worker(user, db)
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None)).order_by(Order.pack_date)).all()
#~     relevant_ids = {worker.id}
#~     for order in orders:
#~         if any(item.worker_id == worker.id for item in order.items):
#~             relevant_ids.update(item.worker_id for item in order.items if item.worker_id is not None)
#~     manager = db.scalar(select(Worker).where(Worker.is_manager.is_(True), Worker.can_login.is_(True)).order_by(Worker.id).limit(1))
#~     if manager:
#~         relevant_ids.add(manager.id)
#~     people = db.scalars(select(Worker).where(Worker.id.in_(relevant_ids))).all() if relevant_ids else []
#~     return [worker_json(person) for person in people]
#~ 
#~ 
#~ @router.patch("/worker/tasks/{item_id}/complete")
#~ def complete_worker_task(item_id: int, db: Db, user: CurrentUser):
#~     worker = get_linked_worker(user, db)
#~     item = db.get(OrderItem, item_id)
#~     if item is None or item.worker_id != worker.id:
#~         raise HTTPException(status_code=404, detail="Task not found")
#~     order = db.get(Order, item.order_id)
#~     if order is None or order.cancelled_at is not None:
#~         raise HTTPException(status_code=404, detail="Task not found")
#~     today = datetime.now(IST).date()
#~     if order.pack_date > today:
#~         raise HTTPException(status_code=409, detail="Upcoming tasks cannot be completed yet")
#~     if not item.packed:
#~         item.packed = True
#~         item.packed_at = datetime.now(timezone.utc)
#~         item.packed_by = user.id
#~         db.commit()
#~     return {"id": item.id, "packed": item.packed, "packed_at": iso_datetime(item.packed_at) if item.packed_at else None}
#~ 
#~ 
#~ @router.get("/worker/notifications")
#~ def worker_notifications(db: Db, user: CurrentUser):
#~     worker = get_linked_worker(user, db)
#~     today = datetime.now(IST).date()
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.items.any(OrderItem.worker_id == worker.id))
#~                         .order_by(Order.pack_date)).all()
#~     rows = []
#~     for order in orders:
#~         for item in order.items:
#~             if item.worker_id != worker.id:
#~                 continue
#~             if not item.packed and order.pack_date <= today:
#~                 rows.append({"type": "new_task", "item_id": str(item.id), "title": f"New task: {item.vegetable} {item.kg:g} kg",
#~                              "store_name": order.store.name, "pack_date": order.pack_date.isoformat(), "placed_at": iso_datetime(order.placed_at)})
#~             elif not item.packed and order.pack_date > today:
#~                 rows.append({"type": "upcoming", "item_id": str(item.id), "title": f"Coming later: {item.vegetable} {item.kg:g} kg",
#~                              "store_name": order.store.name, "pack_date": order.pack_date.isoformat()})
#~             elif item.packed and order.pack_date == today:
#~                 rows.append({"type": "completed", "item_id": str(item.id), "title": "Task completed",
#~                              "store_name": order.store.name, "pack_date": order.pack_date.isoformat()})
#~     return rows
#~ 
#~ 
#~ @router.get("/worker/profile")
#~ def worker_profile(db: Db, user: CurrentUser):
#~     worker = get_linked_worker(user, db)
#~     today = datetime.now(IST).date()
#~     start = today.replace(day=1)
#~     month_orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= start, Order.pack_date <= today)).all()
#~     tasks = [item for order in month_orders for item in order.items if item.worker_id == worker.id]
#~     manager = db.scalar(select(Worker).where(Worker.is_manager.is_(True), Worker.can_login.is_(True)).order_by(Worker.id).limit(1))
#~     done = sum(1 for item in tasks if item.packed)
#~     return {"worker": worker_json(worker), "manager_name": manager.name if manager else None,
#~             "month": today.strftime("%Y-%m"), "given": len(tasks), "done": done,
#~             "percent": round(done * 100 / len(tasks)) if tasks else 0,
#~             "kg_packed": round(sum(item.kg for item in tasks if item.packed), 2)}
#~ 
#~ 
#~ def report_data(db: Session, start: date, end: date) -> tuple[list[Order], list[Worker]]:
#~     orders = db.scalars(
#~         select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= start, Order.pack_date <= end)
#~         .order_by(Order.pack_date, Order.number)
#~     ).all()
#~     workers = db.scalars(select(Worker).where(Worker.on_duty.is_(True), Worker.is_manager.is_(False)).order_by(Worker.name)).all()
#~     return orders, workers
#~ 
#~ 
#~ def build_report(orders: list[Order], workers: list[Worker], daily: bool, start: date, end: date) -> dict:
#~     items = [(order, item) for order in orders for item in order.items]
#~     worker_rows = []
#~     for worker in workers:
#~         assigned = [(order, item) for order, item in items if item.worker_id == worker.id]
#~         done = sum(1 for _, item in assigned if item.packed)
#~         worker_rows.append({"worker_id": worker.id, "worker_name": worker.name, "given": len(assigned), "done": done,
#~                             "percent": round(done * 100 / len(assigned)) if assigned else 0,
#~                             "kg_packed": round(sum(item.kg for _, item in assigned if item.packed), 2)})
#~     if daily:
#~         return {
#~             "period": "day", "date": start.isoformat(), "order_count": len(orders),
#~             "tasks_given": len(items), "tasks_done": sum(1 for _, item in items if item.packed),
#~             "kg_packed": round(sum(item.kg for _, item in items if item.packed), 2),
#~             "workers": worker_rows,
#~             "tasks": [{"order_number": str(order.number), "store_name": order.store.name,
#~                        "vegetable": item.vegetable, "kg": item.kg,
#~                        "worker_id": item.worker_id, "worker_name": next((w.name for w in workers if w.id == item.worker_id), None),
#~                        "status": "done" if item.packed else "pending"}
#~                       for order, item in items],
#~         }
#~     by_day: dict[date, dict] = {
#~         start + timedelta(days=offset): {"date": (start + timedelta(days=offset)).isoformat(), "orders": 0, "kg_packed": 0.0}
#~         for offset in range((end - start).days + 1)
#~     }
#~     counted_orders: set[int] = set()
#~     for order, item in items:
#~         row = by_day[order.pack_date]
#~         if order.id not in counted_orders:
#~             row["orders"] += 1
#~             counted_orders.add(order.id)
#~         if item.packed:
#~             row["kg_packed"] += item.kg
#~     days = [{**row, "kg_packed": round(row["kg_packed"], 2)} for _, row in sorted(by_day.items())]
#~     return {"period": "month", "from": start.isoformat(), "through": end.isoformat(), "order_count": len(orders),
#~             "tasks_given": sum(row["given"] for row in worker_rows),
#~             "tasks_done": sum(row["done"] for row in worker_rows),
#~             "kg_packed": round(sum(row["kg_packed"] for row in worker_rows), 2),
#~             "workers": worker_rows, "days": days}
#~ 
#~ 
#~ @router.get("/reports/day")
#~ def daily_report(db: Db, user: StaffUser):
#~     today = datetime.now(IST).date()
#~     orders, workers = report_data(db, today, today)
#~     return build_report(orders, workers, daily=True, start=today, end=today)
#~ 
#~ 
#~ @router.get("/reports/month")
#~ def monthly_report(db: Db, user: StaffUser, month: str | None = None):
#~     today = datetime.now(IST).date()
#~     try:
#~         year, month_number = (int(part) for part in (month or today.strftime("%Y-%m")).split("-"))
#~         first = date(year, month_number, 1)
#~     except (ValueError, TypeError):
#~         raise HTTPException(status_code=422, detail="month must use YYYY-MM format")
#~     if first > today.replace(day=1):
#~         raise HTTPException(status_code=422, detail="Future months are not available")
#~     end = min(today, date(year + (month_number == 12), month_number % 12 + 1, 1) - timedelta(days=1))
#~     orders, workers = report_data(db, first, end)
#~     return build_report(orders, workers, daily=False, start=first, end=end)
#~ 
#~ 
#~ def parse_month(month: str | None) -> tuple[date, date, date]:
#~     today = datetime.now(IST).date()
#~     try:
#~         year, month_number = (int(part) for part in (month or today.strftime("%Y-%m")).split("-"))
#~         first = date(year, month_number, 1)
#~     except (ValueError, TypeError):
#~         raise HTTPException(status_code=422, detail="month must use YYYY-MM format")
#~     if first > today.replace(day=1):
#~         raise HTTPException(status_code=422, detail="Future months are not available")
#~     next_month = date(year + (month_number == 12), month_number % 12 + 1, 1)
#~     return first, next_month - timedelta(days=1), today
#~ 
#~ 
#~ @router.get("/stats/day-totals")
#~ def day_totals(db: Db, user: StaffUser, month: str | None = None):
#~     first, _, today = parse_month(month)
#~     end = min(today - timedelta(days=1), (first.replace(day=28) + timedelta(days=4)).replace(day=1) - timedelta(days=1))
#~     if end < first:
#~         return []
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= first, Order.pack_date <= end)).all()
#~     by_date = {order.pack_date: [] for order in orders}
#~     for order in orders:
#~         by_date[order.pack_date].append(order)
#~     result = []
#~     current = first
#~     while current <= end:
#~         day_orders = by_date.get(current, [])
#~         result.append({"date": current.isoformat(), "orders": len(day_orders),
#~                        "kg": round(sum(item.kg for order in day_orders for item in order.items if item.packed))})
#~         current += timedelta(days=1)
#~     return result
#~ 
#~ 
#~ @router.get("/stats/worker-totals")
#~ def worker_totals(db: Db, user: StaffUser, month: str | None = None):
#~     first, _, today = parse_month(month)
#~     end = today - timedelta(days=1)
#~     if end < first:
#~         return []
#~     workers = db.scalars(select(Worker).where(Worker.on_duty.is_(True), Worker.is_manager.is_(False))).all()
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= first, Order.pack_date <= end)).all()
#~     items = [item for order in orders for item in order.items]
#~     return [{"worker_id": worker.id,
#~              "done": sum(1 for item in items if item.worker_id == worker.id and item.packed),
#~              "given": sum(1 for item in items if item.worker_id == worker.id),
#~              "kg": round(sum(item.kg for item in items if item.worker_id == worker.id and item.packed))}
#~             for worker in workers]
#~ 
#~ 
#~ app.include_router(router)
#~ 