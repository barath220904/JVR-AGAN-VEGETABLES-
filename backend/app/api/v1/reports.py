# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Reports and statistics for owner and manager."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import Db, StaffUser
#~ from app.services import report_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ @router.get("/reports/day")
#~ def daily_report(db: Db, user: StaffUser):
#~     return report_service.daily_report(db)
#~ 
#~ 
#~ @router.get("/reports/month")
#~ def monthly_report(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.monthly_report(db, month)
#~ 
#~ 
#~ @router.get("/stats/day-totals")
#~ def day_totals(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.day_totals(db, month)
#~ 
#~ 
#~ @router.get("/stats/worker-totals")
#~ def worker_totals(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.worker_totals(db, month)
