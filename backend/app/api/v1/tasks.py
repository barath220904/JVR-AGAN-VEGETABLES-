# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Task assignment (owner and manager) and task completion (worker)."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import CurrentUser, Db, StaffUser
#~ from app.schemas.task import WorkerAssignment
#~ from app.services import task_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ @router.patch("/order-items/{item_id}")
#~ def assign_worker(item_id: int, payload: WorkerAssignment, db: Db, user: StaffUser):
#~     return task_service.assign_worker(db, item_id, payload.worker_id)
#~ 
#~ 
#~ @router.get("/worker/tasks")
#~ def worker_tasks(db: Db, user: CurrentUser):
#~     return task_service.worker_tasks(db, user)
#~ 
#~ 
#~ @router.patch("/worker/tasks/{item_id}/complete")
#~ def complete_worker_task(item_id: int, db: Db, user: CurrentUser):
#~     return task_service.complete_task(db, item_id, user)
