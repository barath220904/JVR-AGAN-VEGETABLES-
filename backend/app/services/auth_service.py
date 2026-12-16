# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Sign-in, sign-up, sessions and the owner account."""
#~ import logging
#~ from datetime import datetime, timedelta, timezone
#~ 
#~ from fastapi import HTTPException, Request
#~ from sqlalchemy import select
#~ from sqlalchemy.exc import IntegrityError
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.core.config import get_settings
#~ from app.core.security import HITS, client_ip, create_access_token, decode_token, password_hash, throttle, too_many
#~ from app.models import BusinessProfileRecord, RevokedToken, User, Worker
#~ from app.schemas.auth import Login, PhoneCheck, SetPin, WorkerRegistration
#~ from app.schemas.user import user_json
#~ from app.utils.helpers import utc_now
#~ 
#~ logger = logging.getLogger(__name__)
#~ 
#~ 
#~ # Runs at startup. Creates or updates the owner account to match the server settings,
#~ # demotes and disables any previous owner, and creates the business profile if missing.
#~ # Raises RuntimeError if the owner's number already belongs to a worker.
#~ def ensure_owner(db: Session) -> None:
#~     """The owner is defined by OWNER_PHONE and OWNER_PASSWORD in the server settings, not by anything typed in the app."""
#~     settings = get_settings()
#~     phone, password = settings.owner_phone, settings.owner_password
#~     user = db.scalar(select(User).where(User.phone == phone))
#~     if user is None:
#~         user = User(name=settings.owner_name, phone=phone, password_hash=password_hash.hash(password), role="owner")
#~         db.add(user)
#~     else:
#~         if user.role != "owner" and db.scalar(select(Worker.id).where(Worker.user_id == user.id)) is not None:
#~             raise RuntimeError("OWNER_PHONE already belongs to a worker. Remove that worker first or choose another number")
#~         user.role, user.active = "owner", True
#~         if not user.password_hash or not password_hash.verify(password, user.password_hash):
#~             user.password_hash = password_hash.hash(password)
#~     db.flush()
#~     # Only one owner: if OWNER_PHONE was changed, the old owner account stops working.
#~     for other in db.scalars(select(User).where(User.role == "owner", User.id != user.id)).all():
#~         other.active = False
#~         other.role = "worker"
#~     if db.get(BusinessProfileRecord, 1) is None:
#~         db.add(BusinessProfileRecord(id=1, name="JVR Agan Vegetables", owner_name=user.name))
#~     db.commit()
#~ 
#~ 
#~ # The team member record behind a login, if there is one.
#~ def _linked_worker_record(db: Session, user: User) -> Worker | None:
#~     return db.scalar(select(Worker).where(Worker.user_id == user.id))
#~ 
#~ 
#~ # The reply to every successful sign-in: a new token and the user.
#~ def _session_for(user: User, db: Session) -> dict:
#~     token = create_access_token(user.id)
#~     return {"token": token, "user": user_json(user, _linked_worker_record(db, user))}
#~ 
#~ 
#~ def check_phone(db: Session, payload: PhoneCheck, request: Request) -> dict:
#~     """Tells the app what to ask next. The owner number lives only in the server's OWNER_PHONE setting."""
#~     throttle(request, "check", 30, timedelta(minutes=1))
#~     if payload.phone == get_settings().owner_phone:
#~         return {"status": "owner_login"}
#~     user = db.scalar(select(User).where(User.phone == payload.phone))
#~     if user is None and db.scalar(select(Worker.id).where(Worker.phone == payload.phone)) is None:
#~         return {"status": "unknown"}
#~     if user is None or not user.active:
#~         return {"status": "disabled"}
#~     return {"status": "member" if user.password_hash else "set_pin"}
#~ 
#~ 
#~ # Checks the password or PIN and returns a session.
#~ #
#~ # Errors: 401 unknown number or wrong secret, 409 no PIN yet, 429 too many wrong tries.
#~ # Only failed attempts count towards the lockout, and a success clears this address's count.
#~ def login(db: Session, payload: Login, request: Request) -> dict:
#~     ip = client_ip(request)
#~     # Wrong passwords are counted per phone and address (so a stranger cannot lock the owner out)
#~     # and per phone overall (so a spread-out guessing attack still stops).
#~     if too_many(f"fail:{payload.phone}:{ip}", 5, timedelta(minutes=5), record=False) or \
#~             too_many(f"fail:{payload.phone}", 30, timedelta(minutes=30), record=False):
#~         logger.warning("Sign-in blocked after repeated wrong attempts from %s", ip)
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
#~         logger.warning("Wrong password for user %s from %s", user.id, ip)
#~         raise HTTPException(status_code=401, detail="Wrong password" if user.role == "owner" else "Wrong PIN")
#~     HITS.pop(f"fail:{payload.phone}:{ip}", None)
#~     return _session_for(user, db)
#~ 
#~ 
#~ def set_pin(db: Session, payload: SetPin, request: Request) -> dict:
#~     """First sign-in for accounts the owner created: the person chooses their own PIN. Not allowed once a PIN exists."""
#~     throttle(request, "set-pin", 10, timedelta(hours=1))
#~     user = db.scalar(select(User).where(User.phone == payload.phone, User.active.is_(True)))
#~     if user is None or user.role == "owner":
#~         raise HTTPException(status_code=404, detail="This number is not registered. Join first.")
#~     if user.password_hash:
#~         raise HTTPException(status_code=409, detail="A PIN is already set. Ask the owner to reset it.")
#~     user.password_hash = password_hash.hash(payload.pin)
#~     db.commit()
#~     return _session_for(user, db)
#~ 
#~ 
#~ def register_worker(db: Session, payload: WorkerRegistration, request: Request) -> dict:
#~     """Anyone whose number is not the owner's joins as a worker with a PIN they choose; the owner can promote them later."""
#~     throttle(request, "join", 10, timedelta(hours=1))
#~     if payload.phone == get_settings().owner_phone:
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
#~     return _session_for(user, db)
#~ 
#~ 
#~ # Current details of the signed-in user.
#~ def me(db: Session, user: User) -> dict:
#~     return user_json(user, _linked_worker_record(db, user))
#~ 
#~ 
#~ # Adds a token to the logged-out list. merge() makes revoking twice harmless.
#~ def _revoke(db: Session, data: dict) -> None:
#~     db.merge(RevokedToken(jti=data["jti"], expires_at=datetime.fromtimestamp(data["exp"], timezone.utc)))
#~ 
#~ 
#~ # Ends the session and tidies away revocation rows that have expired.
#~ def logout(db: Session, token: str) -> None:
#~     data = decode_token(token)
#~     if data.get("jti"):
#~         _revoke(db, data)
#~         # Tokens past their expiry are rejected anyway, so their revocation rows can go.
#~         for stale in db.scalars(select(RevokedToken).where(RevokedToken.expires_at < utc_now())).all():
#~             db.delete(stale)
#~         db.commit()
#~ 
#~ 
#~ # Revokes the old token and issues a new one.
#~ def refresh_session(db: Session, token: str, user: User) -> dict:
#~     data = decode_token(token)
#~     if data.get("jti"):
#~         _revoke(db, data)
#~     new_token = create_access_token(user.id)
#~     db.commit()
#~     return {"token": new_token, "user": user_json(user, _linked_worker_record(db, user))}
