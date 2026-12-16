# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Reports and statistics for owner and manager."""
#~ from fastapi import APIRouter
#~ 
#~ from app.core.dependencies import Db, StaffUser
#~ from app.services import report_service
#~ 
#~ router = APIRouter()
#~ 
#~ 
#~ # Today's packing report as JSON.
#~ @router.get("/reports/day")
#~ def daily_report(db: Db, user: StaffUser):
#~     return report_service.daily_report(db)
#~ 
#~ 
#~ # A month's report as JSON; "month" is YYYY-MM and defaults to this month.
#~ @router.get("/reports/month")
#~ def monthly_report(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.monthly_report(db, month)
#~ 
#~ 
#~ # Orders and kilograms for each earlier day of the month (today is not included;
#~ # the app adds its own live figures for today).
#~ @router.get("/stats/day-totals")
#~ def day_totals(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.day_totals(db, month)
#~ 
#~ 
#~ # Each worker's done, given and kilograms for earlier days of the month.
#~ @router.get("/stats/worker-totals")
#~ def worker_totals(db: Db, user: StaffUser, month: str | None = None):
#~     return report_service.worker_totals(db, month)
