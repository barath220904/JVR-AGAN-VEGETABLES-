# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Assigning order items to workers and completing them."""
#~ from fastapi import HTTPException
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import Order, OrderItem, User, Worker
#~ from app.services.worker_service import assignable_worker, get_linked_worker
#~ from app.utils.helpers import iso_datetime, today_ist, utc_now
#~ 
#~ 
#~ # Sets or clears who packs a line. A packed line can no longer be moved.
#~ def assign_worker(db: Session, item_id: int, worker_id: int | None) -> dict:
#~     item = db.get(OrderItem, item_id)
#~     if item is None or db.get(Order, item.order_id).cancelled_at is not None:
#~         raise HTTPException(status_code=404, detail="Order item not found")
#~     if item.packed:
#~         raise HTTPException(status_code=409, detail="This item is already packed, so its worker cannot change")
#~     if worker_id is not None:
#~         assignable_worker(db, worker_id)
#~     item.worker_id = worker_id
#~     db.commit()
#~     return {"id": item.id, "worker_id": item.worker_id}
#~ 
#~ 
#~ # The signed-in worker's lines, each with the other lines of the same order.
#~ def worker_tasks(db: Session, user: User) -> list[dict]:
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
#~ # Marks a line packed and records when and by whom.
#~ # Refused for someone else's line, a cancelled order or a future packing date.
#~ # Calling it again on a packed line changes nothing.
#~ def complete_task(db: Session, item_id: int, user: User) -> dict:
#~     worker = get_linked_worker(user, db)
#~     item = db.get(OrderItem, item_id)
#~     if item is None or item.worker_id != worker.id:
#~         raise HTTPException(status_code=404, detail="Task not found")
#~     order = db.get(Order, item.order_id)
#~     if order is None or order.cancelled_at is not None:
#~         raise HTTPException(status_code=404, detail="Task not found")
#~     if order.pack_date > today_ist():
#~         raise HTTPException(status_code=409, detail="Upcoming tasks cannot be completed yet")
#~     if not item.packed:
#~         item.packed = True
#~         item.packed_at = utc_now()
#~         item.packed_by = user.id
#~         db.commit()
#~     return {"id": item.id, "packed": item.packed, "packed_at": iso_datetime(item.packed_at) if item.packed_at else None}
