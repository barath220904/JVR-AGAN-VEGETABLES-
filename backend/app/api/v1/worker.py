# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """The signed-in worker's team, notifications and profile. The services reject other roles."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import CurrentUser, Db
#~ from app.services import notification_service, worker_service
#~ 
#~ router = APIRouter(prefix="/worker")
#~ 
#~ 
#~ @router.get("/team")
#~ def worker_team(db: Db, user: CurrentUser):
#~     return worker_service.team(db, user)
#~ 
#~ 
#~ @router.get("/notifications")
#~ def worker_notifications(db: Db, user: CurrentUser):
#~     return notification_service.worker_notifications(db, user)
#~ 
#~ 
#~ @router.get("/profile")
#~ def worker_profile(db: Db, user: CurrentUser):
#~     return worker_service.profile(db, user)
