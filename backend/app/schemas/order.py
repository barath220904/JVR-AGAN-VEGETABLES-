# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ from datetime import date
#~ 
#~ from pydantic import BaseModel, Field, field_validator
#~ 
#~ from app.models import Order
#~ from app.utils.helpers import iso_datetime
#~ 
#~ 
#~ # One vegetable line: what, how many kilograms and, optionally, who packs it.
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
#~ # A new order for one store and packing date, with at least one line.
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
#~ # An order and its lines as sent to the app.
#~ def order_json(order: Order) -> dict:
#~     return {"id": order.id, "number": str(order.number), "store_id": order.store_id,
#~             "store_name": order.store.name, "pack_date": order.pack_date.isoformat(),
#~             "placed_at": iso_datetime(order.placed_at),
#~             "items": [{"id": i.id, "vegetable": i.vegetable, "kg": i.kg,
#~                        "worker_id": i.worker_id, "packed": i.packed} for i in order.items]}
