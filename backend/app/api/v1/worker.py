# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """The signed-in worker's team, notifications and profile. The services reject other roles."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import CurrentUser, Db
#~ from app.services import notification_service, worker_service
#~ 
#~ router = APIRouter(prefix="/worker")
#~ 
#~ 
#~ # The people the worker works with.
#~ @router.get("/team")
#~ def worker_team(db: Db, user: CurrentUser):
#~     return worker_service.team(db, user)
#~ 
#~ 
#~ # Notices worked out from the worker's own tasks.
#~ @router.get("/notifications")
#~ def worker_notifications(db: Db, user: CurrentUser):
#~     return notification_service.worker_notifications(db, user)
#~ 
#~ 
#~ # The worker's own profile.
#~ @router.get("/profile")
#~ def worker_profile(db: Db, user: CurrentUser):
#~     return worker_service.profile(db, user)
