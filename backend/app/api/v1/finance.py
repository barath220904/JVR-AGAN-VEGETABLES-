# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Owner-only money routes."""
#~ from fastapi import APIRouter, status
#~ 
#~ from app.core.dependencies import Db, OwnerUser
#~ from app.schemas.finance import ExpenseInput, MoneyEntryInput
#~ from app.services import finance_service
#~ 
#~ router = APIRouter(prefix="/finance")
#~ 
#~ 
#~ @router.get("/entries")
#~ def finance_entries(db: Db, user: OwnerUser, store_id: int | None = None):
#~     return finance_service.list_entries(db, store_id)
#~ 
#~ 
#~ @router.post("/entries", status_code=status.HTTP_201_CREATED)
#~ def add_finance_entry(payload: MoneyEntryInput, db: Db, user: OwnerUser):
#~     return finance_service.add_entry(db, payload, user)
#~ 
#~ 
#~ @router.get("/summary")
#~ def finance_summary(db: Db, user: OwnerUser):
#~     return finance_service.summary(db)
#~ 
#~ 
#~ @router.get("/expenses")
#~ def finance_expenses(db: Db, user: OwnerUser):
#~     return finance_service.list_expenses(db)
#~ 
#~ 
#~ @router.post("/expenses", status_code=status.HTTP_201_CREATED)
#~ def add_finance_expense(payload: ExpenseInput, db: Db, user: OwnerUser):
#~     return finance_service.add_expense(db, payload, user)
