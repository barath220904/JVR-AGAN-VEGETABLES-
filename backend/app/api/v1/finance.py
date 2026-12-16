# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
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
#~ # Money given and received; pass store_id to see one store only.
#~ @router.get("/entries")
#~ def finance_entries(db: Db, user: OwnerUser, store_id: int | None = None):
#~     return finance_service.list_entries(db, store_id)
#~ 
#~ 
#~ # Records one "I gave" or "I got" entry.
#~ @router.post("/entries", status_code=status.HTTP_201_CREATED)
#~ def add_finance_entry(payload: MoneyEntryInput, db: Db, user: OwnerUser):
#~     return finance_service.add_entry(db, payload, user)
#~ 
#~ 
#~ # Totals and balances across all stores.
#~ @router.get("/summary")
#~ def finance_summary(db: Db, user: OwnerUser):
#~     return finance_service.summary(db)
#~ 
#~ 
#~ # The business's own expenses.
#~ @router.get("/expenses")
#~ def finance_expenses(db: Db, user: OwnerUser):
#~     return finance_service.list_expenses(db)
#~ 
#~ 
#~ # Records one expense.
#~ @router.post("/expenses", status_code=status.HTTP_201_CREATED)
#~ def add_finance_expense(payload: ExpenseInput, db: Db, user: OwnerUser):
#~     return finance_service.add_expense(db, payload, user)
