# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Small reusable helpers with no database or web dependencies."""
#~ from datetime import date, datetime, timedelta, timezone
#~ 
#~ # India has no daylight saving, so a fixed offset avoids needing the tz database (missing on Windows).
#~ IST = timezone(timedelta(hours=5, minutes=30), "IST")
#~ 
#~ 
#~ # Current time in UTC. All timestamps are stored this way.
#~ def utc_now() -> datetime:
#~     return datetime.now(timezone.utc)
#~ 
#~ 
#~ # Today's date in India. Packing days and reports follow this, not the server clock.
#~ def today_ist() -> date:
#~     return datetime.now(IST).date()
#~ 
#~ 
#~ # Formats a stored time for the app as ISO 8601 in UTC.
#~ # A value without a timezone is assumed to already be UTC.
#~ def iso_datetime(value: datetime) -> str:
#~     if value.tzinfo is None:
#~         value = value.replace(tzinfo=timezone.utc)
#~     return value.astimezone(timezone.utc).isoformat()
#~ 
#~ 
#~ # First day of the month after "first", rolling December over into January.
#~ def next_month_start(first: date) -> date:
#~     return date(first.year + (first.month == 12), first.month % 12 + 1, 1)
#~ 
#~ 
#~ # done as a whole percentage of total; 0 when there is nothing to do.
#~ def percent(done: int, total: int) -> int:
#~     return round(done * 100 / total) if total else 0
