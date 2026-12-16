# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Team views shared by owner and manager."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import Db, StaffUser
#~ from app.services import worker_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ # Every team member, for assigning work and showing progress.
#~ @router.get("/workers")
#~ def list_workers(db: Db, user: StaffUser):
#~     return worker_service.list_workers(db)
