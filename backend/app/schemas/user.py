# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ from pydantic import BaseModel, Field, field_validator
#~ 
#~ from app.models import User, Worker
#~ 
#~ 
#~ class WorkerInput(BaseModel):
#~     name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     work_role: str = Field(default="loader", pattern=r"^(loader|weigher|sorter|driver|packer)$")
#~     can_login: bool = True
#~     on_duty: bool = True
#~     is_manager: bool = False
#~ 
#~     @field_validator("name")
#~     @classmethod
#~     def clean_name(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Name cannot be blank")
#~         return value
#~ 
#~ 
#~ def user_json(user: User, worker: Worker | None) -> dict:
#~     return {"id": user.id, "name": user.name, "phone": user.phone, "role": user.role,
#~             "worker_id": worker.id if worker else None}
#~ 
#~ 
#~ def worker_json(worker: Worker) -> dict:
#~     return {"id": str(worker.id), "name": worker.name, "phone": worker.phone, "role": worker.work_role,
#~             "can_login": worker.can_login, "on_duty": worker.on_duty, "is_manager": worker.is_manager}
