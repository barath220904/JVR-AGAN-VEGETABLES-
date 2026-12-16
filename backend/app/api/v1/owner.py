# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Team management, business settings and backups. Owner only, except reading the business profile."""
#~ from fastapi import APIRouter, status
#~ 
#~ from app.core.dependencies import CurrentUser, Db, OwnerUser
#~ from app.schemas.settings import BackupInput, BusinessProfileInput
#~ from app.schemas.user import WorkerInput
#~ from app.services import backup_service, settings_service, worker_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ # Adds a team member.
#~ @router.post("/workers", status_code=status.HTTP_201_CREATED)
#~ def create_worker(payload: WorkerInput, db: Db, user: OwnerUser):
#~     return worker_service.create_worker(db, payload)
#~ 
#~ 
#~ # Changes a team member's name, phone, duty, login or manager setting.
#~ @router.patch("/workers/{worker_id}")
#~ def update_worker(worker_id: int, payload: WorkerInput, db: Db, user: OwnerUser):
#~     return worker_service.update_worker(db, worker_id, payload)
#~ 
#~ 
#~ # Removes a team member.
#~ @router.delete("/workers/{worker_id}", status_code=status.HTTP_204_NO_CONTENT)
#~ def delete_worker(worker_id: int, db: Db, user: OwnerUser):
#~     worker_service.delete_worker(db, worker_id)
#~ 
#~ 
#~ @router.post("/workers/{worker_id}/reset-pin")
#~ def reset_worker_pin(worker_id: int, db: Db, user: OwnerUser):
#~     """Forgot PIN: clears it so the person chooses a new one the next time they sign in."""
#~     return worker_service.reset_pin(db, worker_id)
#~ 
#~ 
#~ # Business profile; any signed-in user may read it.
#~ @router.get("/settings/business")
#~ def get_business_settings(db: Db, user: CurrentUser):
#~     return settings_service.get_business(db, user)
#~ 
#~ 
#~ # Saves the business profile.
#~ @router.put("/settings/business")
#~ def update_business_settings(payload: BusinessProfileInput, db: Db, user: OwnerUser):
#~     return settings_service.update_business(db, payload, user)
#~ 
#~ 
#~ # History of earlier backups.
#~ @router.get("/backups")
#~ def list_backups(db: Db, user: OwnerUser):
#~     return backup_service.list_backups(db)
#~ 
#~ 
#~ # Makes a backup now. The body with a note is optional.
#~ @router.post("/backups", status_code=status.HTTP_201_CREATED)
#~ def run_backup(db: Db, user: OwnerUser, payload: BackupInput | None = None):
#~     return backup_service.run_backup(db, payload)
