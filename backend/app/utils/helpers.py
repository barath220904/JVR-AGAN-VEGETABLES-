# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Small reusable helpers with no database or web dependencies."""
#~ from datetime import date, datetime, timedelta, timezone
#~ 
#~ # India has no daylight saving, so a fixed offset avoids needing the tz database (missing on Windows).
#~ IST = timezone(timedelta(hours=5, minutes=30), "IST")
#~ 
#~ 
#~ def utc_now() -> datetime:
#~     return datetime.now(timezone.utc)
#~ 
#~ 
#~ def today_ist() -> date:
#~     return datetime.now(IST).date()
#~ 
#~ 
#~ def iso_datetime(value: datetime) -> str:
#~     if value.tzinfo is None:
#~         value = value.replace(tzinfo=timezone.utc)
#~     return value.astimezone(timezone.utc).isoformat()
#~ 
#~ 
#~ def next_month_start(first: date) -> date:
#~     return date(first.year + (first.month == 12), first.month % 12 + 1, 1)
#~ 
#~ 
#~ def percent(done: int, total: int) -> int:
#~     return round(done * 100 / total) if total else 0
