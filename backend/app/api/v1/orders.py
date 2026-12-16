# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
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
#~ @router.get("/orders")
#~ def list_orders(db: Db, user: StaffUser):
#~     return order_service.list_orders(db)
#~ 
#~ 
#~ @router.get("/orders/{order_id}")
#~ def get_order(order_id: int, db: Db, user: StaffUser):
#~     return order_service.get_order(db, order_id)
#~ 
#~ 
#~ @router.post("/orders", status_code=status.HTTP_201_CREATED)
#~ def create_order(payload: NewOrder, db: Db, user: StaffUser):
#~     return order_service.create_order(db, payload, user)
#~ 
#~ 
#~ @router.delete("/orders/{order_id}", status_code=status.HTTP_204_NO_CONTENT)
#~ def cancel_order(order_id: int, db: Db, user: OwnerUser):
#~     order_service.cancel_order(db, order_id, user)
#~ 
#~ 
#~ @router.get("/stores")
#~ def list_stores(db: Db, user: StaffUser):
#~     return order_service.list_stores(db)
