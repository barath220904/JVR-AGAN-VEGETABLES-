# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Orders and stores. Owner and manager; only the owner cancels."""
#~ from fastapi import APIRouter, status
#~ 
#~ from app.core.dependencies import Db, OwnerUser, StaffUser
#~ from app.schemas.order import NewOrder
#~ from app.services import order_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ # All orders with their items.
#~ @router.get("/orders")
#~ def list_orders(db: Db, user: StaffUser):
#~     return order_service.list_orders(db)
#~ 
#~ 
#~ # One order.
#~ @router.get("/orders/{order_id}")
#~ def get_order(order_id: int, db: Db, user: StaffUser):
#~     return order_service.get_order(db, order_id)
#~ 
#~ 
#~ # Saves a new order for a store, with one line per vegetable.
#~ @router.post("/orders", status_code=status.HTTP_201_CREATED)
#~ def create_order(payload: NewOrder, db: Db, user: StaffUser):
#~     return order_service.create_order(db, payload, user)
#~ 
#~ 
#~ # Cancels an order. The row is kept and marked, not deleted.
#~ @router.delete("/orders/{order_id}", status_code=status.HTTP_204_NO_CONTENT)
#~ def cancel_order(order_id: int, db: Db, user: OwnerUser):
#~     order_service.cancel_order(db, order_id, user)
#~ 
#~ 
#~ # Known stores.
#~ @router.get("/stores")
#~ def list_stores(db: Db, user: StaffUser):
#~     return order_service.list_stores(db)
