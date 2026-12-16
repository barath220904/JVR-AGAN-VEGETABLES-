# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ from pydantic import BaseModel, Field
#~ 
#~ from app.models import ExpenseRecord, FinanceEntryRecord
#~ from app.utils.helpers import iso_datetime
#~ 
#~ 
#~ # One "I gave" (gave=True) or "I got" entry. The amount is whole rupees above zero.
#~ class MoneyEntryInput(BaseModel):
#~     store_id: int
#~     gave: bool
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ # One business expense; the category must be from the fixed list in the pattern.
#~ class ExpenseInput(BaseModel):
#~     category: str = Field(pattern=r"^(wages|diesel|transport|rent|packing|food|other)$")
#~     amount: int = Field(gt=0)
#~     note: str = Field(default="", max_length=500)
#~ 
#~ 
#~ # A money entry for the app. balance is the store's balance right after this entry.
#~ # store_id is sent as text because the app keeps ids as strings.
#~ def finance_entry_json(entry: FinanceEntryRecord, balance: int) -> dict:
#~     return {"id": entry.id, "store_id": str(entry.store_id), "gave": entry.gave,
#~             "amount": entry.amount, "note": entry.note, "at": iso_datetime(entry.at), "balance_after": balance}
#~ 
#~ 
#~ # An expense as sent to the app.
#~ def expense_json(expense: ExpenseRecord) -> dict:
#~     return {"id": expense.id, "category": expense.category, "amount": expense.amount,
#~             "note": expense.note, "at": iso_datetime(expense.at)}
