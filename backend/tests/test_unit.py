# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """No database needed."""
#~ from datetime import date, datetime, timedelta
#~ 
#~ import pytest
#~ from pydantic import ValidationError
#~ 
#~ from app.core import security
#~ from app.core.config import Settings
#~ from app.models import FinanceEntryRecord
#~ from app.schemas.order import NewOrder
#~ from app.schemas.settings import BusinessProfileInput
#~ from app.services.finance_service import signed_amount
#~ from app.services.report_service import build_report
#~ from app.utils.helpers import iso_datetime, next_month_start, percent
#~ 
#~ 
#~ # Percentage and month arithmetic.
#~ def test_helpers():
#~     assert next_month_start(date(2026, 12, 1)) == date(2027, 1, 1)
#~     assert percent(1, 3) == 33 and percent(0, 0) == 0
#~     assert iso_datetime(datetime(2026, 1, 2, 3, 4)) == "2026-01-02T03:04:00+00:00"
#~ 
#~ 
#~ # Money given counts up, money received counts down.
#~ def test_signed_amount():
#~     assert signed_amount(FinanceEntryRecord(gave=True, amount=5)) == 5
#~     assert signed_amount(FinanceEntryRecord(gave=False, amount=5)) == -5
#~ 
#~ 
#~ # Days without orders still appear.
#~ def test_empty_month_report_has_every_day():
#~     report = build_report([], [], daily=False, start=date(2026, 2, 1), end=date(2026, 2, 28))
#~     assert len(report["days"]) == 28 and report["tasks_given"] == 0
#~ 
#~ 
#~ # Bad input is rejected by the request models.
#~ def test_schema_validation():
#~     with pytest.raises(ValidationError):
#~         NewOrder(store_name="  ", pack_date=date.today(), items=[{"vegetable": "a", "kg": 1}])
#~     with pytest.raises(ValidationError):
#~         NewOrder(store_name="a", pack_date=date.today(), items=[])
#~     assert BusinessProfileInput(name=" a ", owner_name="b", gstin="abcde1234567890").gstin == "ABCDE1234567890"
#~ 
#~ 
#~ # The limit applies after the allowed number of hits.
#~ def test_rate_limit():
#~     security.HITS.clear()
#~     window = timedelta(minutes=1)
#~     assert not security.too_many("k", 2, window)
#~     assert not security.too_many("k", 2, window)
#~     assert security.too_many("k", 2, window)
#~ 
#~ 
#~ # The API will not start with a weak signing key.
#~ def test_weak_secret_is_refused():
#~     settings = Settings(database_url="x", jwt_secret="short", owner_phone="9000000000", owner_password="12345678",
#~                         owner_name="o", backup_dir=".", enable_docs=False, log_level="INFO")
#~     with pytest.raises(RuntimeError, match="JWT_SECRET"):
#~         settings.validate_for_api()
