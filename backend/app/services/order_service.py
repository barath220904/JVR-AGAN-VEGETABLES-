# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Orders and the stores that place them."""
#~ import logging
#~ from datetime import timedelta
#~ 
#~ from fastapi import HTTPException
#~ from sqlalchemy import func, select
#~ from sqlalchemy.exc import IntegrityError
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import Order, OrderItem, Store, User
#~ from app.schemas.customer import store_json
#~ from app.schemas.order import NewOrder, order_json
#~ from app.services.worker_service import assignable_worker
#~ from app.utils.helpers import today_ist, utc_now
#~ 
#~ logger = logging.getLogger(__name__)
#~ 
#~ 
#~ # An order that exists and is not cancelled, otherwise 404.
#~ def _get_open_order(db: Session, order_id: int) -> Order:
#~     order = db.scalar(select(Order).where(Order.id == order_id, Order.cancelled_at.is_(None)))
#~     if order is None:
#~         raise HTTPException(status_code=404, detail="Order not found")
#~     return order
#~ 
#~ 
#~ # Open orders by packing date, newest order number first within a date.
#~ def list_orders(db: Session) -> list[dict]:
#~     orders = db.scalars(select(Order).where(Order.cancelled_at.is_(None)).order_by(Order.pack_date, Order.number.desc())).all()
#~     return [order_json(order) for order in orders]
#~ 
#~ 
#~ # One open order.
#~ def get_order(db: Session, order_id: int) -> dict:
#~     return order_json(_get_open_order(db, order_id))
#~ 
#~ 
#~ # Matches the store name ignoring letter case, adding the store if it is new.
#~ def _find_or_create_store(db: Session, name: str) -> Store:
#~     store = db.scalar(select(Store).where(func.lower(Store.name) == name.casefold()))
#~     if store is None:
#~         store = Store(name=name)
#~         db.add(store)
#~         db.flush()
#~     return store
#~ 
#~ 
#~ # Validates and saves a new order.
#~ #
#~ # The pack date must be between today and a year ahead, vegetables may not repeat,
#~ # and any chosen worker must be on duty. The next order number is taken from the
#~ # latest one; if two phones collide, the save is retried up to five times.
#~ def create_order(db: Session, payload: NewOrder, user: User) -> dict:
#~     today = today_ist()
#~     if payload.pack_date < today:
#~         raise HTTPException(status_code=422, detail="Pack date cannot be in the past")
#~     if payload.pack_date > today + timedelta(days=366):
#~         raise HTTPException(status_code=422, detail="Pack date is too far ahead")
#~     names = [item.vegetable.casefold() for item in payload.items]
#~     if len(names) != len(set(names)):
#~         raise HTTPException(status_code=422, detail="Vegetables must be unique within an order")
#~     for item in payload.items:
#~         if item.worker_id is not None:
#~             assignable_worker(db, item.worker_id)
#~     user_id = user.id  # read before any rollback expires the object
#~     store = _find_or_create_store(db, payload.store_name)
#~     for attempt in range(5):
#~         number = (db.scalar(select(Order.number).order_by(Order.number.desc()).limit(1)) or 2484) + 1
#~         order = Order(number=number, store_id=store.id, pack_date=payload.pack_date, created_by=user_id,
#~                       items=[OrderItem(vegetable=i.vegetable, kg=i.kg, worker_id=i.worker_id, packed=False) for i in payload.items])
#~         db.add(order)
#~         try:
#~             db.commit()
#~             break
#~         except IntegrityError:
#~             # Another phone took this order number first, or the store was just added: try again.
#~             db.rollback()
#~             logger.warning("Order number %s was taken, retrying", number)
#~             store = _find_or_create_store(db, payload.store_name)
#~             if attempt == 4:
#~                 raise HTTPException(status_code=409, detail="Could not save the order. Please try again.")
#~     db.refresh(order)
#~     logger.info("Order %s created by user %s", order.number, user_id)
#~     return order_json(order)
#~ 
#~ 
#~ # Marks an order cancelled and records who did it. Nothing is deleted.
#~ def cancel_order(db: Session, order_id: int, user: User) -> None:
#~     order = _get_open_order(db, order_id)
#~     order.cancelled_at = utc_now()
#~     order.cancelled_by = user.id
#~     db.commit()
#~     logger.info("Order %s cancelled by user %s", order.number, user.id)
#~ 
#~ 
#~ # All stores by name.
#~ def list_stores(db: Session) -> list[dict]:
#~     return [store_json(s) for s in db.scalars(select(Store).order_by(Store.name)).all()]
