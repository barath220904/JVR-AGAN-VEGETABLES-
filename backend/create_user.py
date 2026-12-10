"""Create or update an owner/manager account from environment variables."""
import os

from pwdlib import PasswordHash
from sqlalchemy import select

from main import SessionLocal, User, Worker

name = os.environ["USER_NAME"].strip()
phone = os.environ["USER_PHONE"].strip()
password = os.environ["USER_PASSWORD"]
role = os.environ["USER_ROLE"].strip().lower()
if not name or not phone.isdigit() or len(phone) != 10 or role not in {"owner", "manager"}:
    raise SystemExit("Set USER_NAME, 10-digit USER_PHONE, USER_PASSWORD, USER_ROLE=owner|manager")

with SessionLocal() as db:
    user = db.scalar(select(User).where(User.phone == phone))
    if user is None:
        user = User(name=name, phone=phone, password_hash=PasswordHash.recommended().hash(password), role=role)
        db.add(user)
    else:
        user.name = name
        user.role = role
        user.password_hash = PasswordHash.recommended().hash(password)
        user.active = True
    db.flush()
    if role == "manager":
        worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
        if worker is None:
            worker = db.scalar(select(Worker).where(Worker.phone == phone))
        if worker is None:
            worker = Worker(name=name, phone=phone, work_role="loader", can_login=True,
                            on_duty=True, is_manager=True, user_id=user.id)
            db.add(worker)
        else:
            worker.name = name
            worker.phone = phone
            worker.can_login = True
            worker.is_manager = True
            worker.user_id = user.id
    db.commit()
print(f"Saved {role} account for {phone}")
