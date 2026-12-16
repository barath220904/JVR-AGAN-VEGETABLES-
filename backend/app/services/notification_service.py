# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Worker notifications, calculated from their tasks."""
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import Order, OrderItem, User
#~ from app.services.worker_service import get_linked_worker
#~ from app.utils.helpers import iso_datetime, today_ist
#~ 
#~ 
#~ # Builds the worker's notices from their order lines:
#~ # due today or earlier and unpacked, coming later, or packed today.
#~ def worker_notifications(db: Session, user: User) -> list[dict]:
#~     worker = get_linked_worker(user, db)
#~     today = today_ist()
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
