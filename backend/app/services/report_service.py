# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Day and month reports and statistics."""
#~ from datetime import date, timedelta
#~ 
#~ from fastapi import HTTPException
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import Order, Worker
#~ from app.utils.helpers import next_month_start, percent, today_ist
#~ 
#~ 
#~ # First day of a "YYYY-MM" month (this month if none given). Future months are refused.
#~ def _month_start(month: str | None, today: date) -> date:
#~     try:
#~         year, month_number = (int(part) for part in (month or today.strftime("%Y-%m")).split("-"))
#~         first = date(year, month_number, 1)
#~     except (ValueError, TypeError):
#~         raise HTTPException(status_code=422, detail="month must use YYYY-MM format")
#~     if first > today.replace(day=1):
#~         raise HTTPException(status_code=422, detail="Future months are not available")
#~     return first
#~ 
#~ 
#~ # Open orders packed between two dates, both included.
#~ def _orders_between(db: Session, start: date, end: date) -> list[Order]:
#~     return db.scalars(
#~         select(Order).where(Order.cancelled_at.is_(None), Order.pack_date >= start, Order.pack_date <= end)
#~         .order_by(Order.pack_date, Order.number)
#~     ).all()
#~ 
#~ 
#~ # On-duty workers who pack; managers are left out of the statistics.
#~ def _packing_workers(db: Session) -> list[Worker]:
#~     return db.scalars(select(Worker).where(Worker.on_duty.is_(True), Worker.is_manager.is_(False)).order_by(Worker.name)).all()
#~ 
#~ 
#~ # Turns orders into report figures.
#~ # daily=True adds the list of every task; otherwise a row for each day is added,
#~ # including days with no orders.
#~ def build_report(orders: list[Order], workers: list[Worker], daily: bool, start: date, end: date) -> dict:
#~     items = [(order, item) for order in orders for item in order.items]
#~     worker_rows = []
#~     for worker in workers:
#~         assigned = [(order, item) for order, item in items if item.worker_id == worker.id]
#~         done = sum(1 for _, item in assigned if item.packed)
#~         worker_rows.append({"worker_id": worker.id, "worker_name": worker.name, "given": len(assigned), "done": done,
#~                             "percent": percent(done, len(assigned)),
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
#~ # Today's report.
#~ def daily_report(db: Session) -> dict:
#~     today = today_ist()
#~     return build_report(_orders_between(db, today, today), _packing_workers(db), daily=True, start=today, end=today)
#~ 
#~ 
#~ # A month's report, ending today for the current month.
#~ def monthly_report(db: Session, month: str | None) -> dict:
#~     today = today_ist()
#~     first = _month_start(month, today)
#~     end = min(today, next_month_start(first) - timedelta(days=1))
#~     return build_report(_orders_between(db, first, end), _packing_workers(db), daily=False, start=first, end=end)
#~ 
#~ 
#~ # Orders and packed kilograms per day, up to yesterday.
#~ def day_totals(db: Session, month: str | None) -> list[dict]:
#~     today = today_ist()
#~     first = _month_start(month, today)
#~     end = min(today - timedelta(days=1), next_month_start(first) - timedelta(days=1))
#~     if end < first:
#~         return []
#~     by_date: dict[date, list[Order]] = {}
#~     for order in _orders_between(db, first, end):
#~         by_date.setdefault(order.pack_date, []).append(order)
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
#~ # Done, given and packed kilograms per worker, up to yesterday.
#~ def worker_totals(db: Session, month: str | None) -> list[dict]:
#~     today = today_ist()
#~     first = _month_start(month, today)
#~     end = today - timedelta(days=1)
#~     if end < first:
#~         return []
#~     workers = db.scalars(select(Worker).where(Worker.on_duty.is_(True), Worker.is_manager.is_(False))).all()
#~     items = [item for order in _orders_between(db, first, end) for item in order.items]
#~     return [{"worker_id": worker.id,
#~              "done": sum(1 for item in items if item.worker_id == worker.id and item.packed),
#~              "given": sum(1 for item in items if item.worker_id == worker.id),
#~              "kg": round(sum(item.kg for item in items if item.worker_id == worker.id and item.packed))}
#~             for worker in workers]
