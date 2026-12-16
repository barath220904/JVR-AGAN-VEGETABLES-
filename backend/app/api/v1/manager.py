# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Team views shared by owner and manager."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import Db, StaffUser
#~ from app.services import worker_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ @router.get("/workers")
#~ def list_workers(db: Db, user: StaffUser):
#~     return worker_service.list_workers(db)
