# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Team management and the signed-in worker's own details."""
#~ import logging
#~ from uuid import uuid4
#~ 
#~ from fastapi import HTTPException
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.core.config import get_settings
#~ from app.models import Order, OrderItem, User, Worker
#~ from app.schemas.user import WorkerInput, worker_json
#~ from app.utils.helpers import percent, today_ist
#~ 
#~ logger = logging.getLogger(__name__)
#~ 
#~ 
#~ # The team member behind a worker login, otherwise 403.
#~ def get_linked_worker(user: User, db: Session) -> Worker:
#~     worker = db.scalar(select(Worker).where(Worker.user_id == user.id))
#~     if user.role != "worker" or worker is None or not worker.can_login or worker.is_manager:
#~         raise HTTPException(status_code=403, detail="Worker account required")
#~     return worker
#~ 
#~ 
#~ # Checks that work may be given to this person.
#~ def assignable_worker(db: Session, worker_id: int) -> Worker:
#~     worker = db.get(Worker, worker_id)
#~     if worker is None or not worker.on_duty or worker.is_manager:
#~         raise HTTPException(status_code=422, detail="Choose an on-duty, non-manager worker")
#~     return worker
#~ 
#~ 
#~ # True if the person still has work waiting on an open order.
#~ def _has_unpacked_items(db: Session, worker_id: int) -> bool:
#~     return db.scalar(select(OrderItem.id).join(Order).where(
#~         OrderItem.worker_id == worker_id, OrderItem.packed.is_(False), Order.cancelled_at.is_(None)).limit(1)) is not None
#~ 
#~ 
#~ # The manager shown to workers.
#~ def _first_manager(db: Session) -> Worker | None:
#~     return db.scalar(select(Worker).where(Worker.is_manager.is_(True), Worker.can_login.is_(True)).order_by(Worker.id).limit(1))
#~ 
#~ 
#~ # Keeps the login account in step with the team record.
#~ # Turning can_login off disables the account; a new account starts with no PIN,
#~ # which the person chooses at first sign-in.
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
#~ # Managers first, then everyone by name.
#~ def list_workers(db: Session) -> list[dict]:
#~     return [worker_json(w) for w in db.scalars(select(Worker).order_by(Worker.is_manager.desc(), Worker.name)).all()]
#~ 
#~ 
#~ # Adds a team member with a unique mobile number.
#~ def create_worker(db: Session, payload: WorkerInput) -> dict:
#~     if payload.phone == get_settings().owner_phone:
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
#~     logger.info("Worker %s added", worker.id)
#~     return worker_json(worker)
#~ 
#~ 
#~ # Saves changes. Someone with unpacked work cannot become a manager.
#~ def update_worker(db: Session, worker_id: int, payload: WorkerInput) -> dict:
#~     worker = db.get(Worker, worker_id)
#~     if worker is None:
#~         raise HTTPException(status_code=404, detail="Worker not found")
#~     if payload.phone == get_settings().owner_phone:
#~         raise HTTPException(status_code=409, detail="This number is reserved for the owner account")
#~     if payload.is_manager and not worker.is_manager and _has_unpacked_items(db, worker_id):
#~         raise HTTPException(status_code=409, detail="Give their unpacked items to another worker before making them a manager")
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
#~ # Removes a team member. Packed lines lose the name, and the login account is kept
#~ # (disabled, with a placeholder phone) so old records still point to it.
#~ def delete_worker(db: Session, worker_id: int) -> None:
#~     worker = db.get(Worker, worker_id)
#~     if worker is None:
#~         raise HTTPException(status_code=404, detail="Worker not found")
#~     if _has_unpacked_items(db, worker_id):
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
#~     logger.info("Worker %s removed", worker_id)
#~ 
#~ 
#~ def reset_pin(db: Session, worker_id: int) -> dict:
#~     """Forgot PIN: clears it so the person chooses a new one the next time they sign in."""
#~     worker = db.get(Worker, worker_id)
#~     account = db.get(User, worker.user_id) if worker is not None and worker.user_id else None
#~     if account is None or account.role == "owner":
#~         raise HTTPException(status_code=404, detail="This person has no login")
#~     account.password_hash = ""
#~     db.commit()
#~     logger.info("PIN cleared for worker %s", worker_id)
#~     return {"message": "PIN cleared"}
#~ 
#~ 
#~ # The worker, the people sharing their orders, and a manager.
#~ def team(db: Session, user: User) -> list[dict]:
#~     worker = get_linked_worker(user, db)
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None)).order_by(Order.pack_date)).all()
#~     relevant_ids = {worker.id}
#~     for order in orders:
#~         if any(item.worker_id == worker.id for item in order.items):
#~             relevant_ids.update(item.worker_id for item in order.items if item.worker_id is not None)
#~     manager = _first_manager(db)
#~     if manager:
#~         relevant_ids.add(manager.id)
#~     people = db.scalars(select(Worker).where(Worker.id.in_(relevant_ids))).all()
#~     return [worker_json(person) for person in people]
#~ 
#~ 
#~ # The worker's details and this month's figures.
#~ def profile(db: Session, user: User) -> dict:
#~     worker = get_linked_worker(user, db)
#~     today = today_ist()
#~     start = today.replace(day=1)
#~     month_orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= start, Order.pack_date <= today)).all()
#~     tasks = [item for order in month_orders for item in order.items if item.worker_id == worker.id]
#~     manager = _first_manager(db)
#~     done = sum(1 for item in tasks if item.packed)
#~     return {"worker": worker_json(worker), "manager_name": manager.name if manager else None,
#~             "month": today.strftime("%Y-%m"), "given": len(tasks), "done": done,
#~             "percent": percent(done, len(tasks)),
#~             "kg_packed": round(sum(item.kg for item in tasks if item.packed), 2)}
