# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ from pydantic import BaseModel, Field
#~ 
#~ from app.models import ExpenseRecord, FinanceEntryRecord
#~ from app.utils.helpers import iso_datetime
#~ 
#~ 
#~ class MoneyEntryInput(BaseModel):
#~     store_id: int
#~     gave: bool
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ class ExpenseInput(BaseModel):
#~     category: str = Field(pattern=r"^(wages|diesel|transport|rent|packing|food|other)$")
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ def finance_entry_json(entry: FinanceEntryRecord, balance: int) -> dict:
#~     return {"id": entry.id, "store_id": str(entry.store_id), "gave": entry.gave,
#~             "amount": entry.amount, "note": entry.note, "at": iso_datetime(entry.at), "balance_after": balance}
#~ 
#~ 
#~ def expense_json(expense: ExpenseRecord) -> dict:
#~     return {"id": expense.id, "category": expense.category, "amount": expense.amount,
#~             "note": expense.note, "at": iso_datetime(expense.at)}
