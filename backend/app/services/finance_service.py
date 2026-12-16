# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Store balances and business expenses."""
#~ from fastapi import HTTPException
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import ExpenseRecord, FinanceEntryRecord, Store, User
#~ from app.schemas.finance import ExpenseInput, MoneyEntryInput, expense_json, finance_entry_json
#~ 
#~ 
#~ def signed_amount(entry: FinanceEntryRecord) -> int:
#~     """Money given to a store raises its balance; money received lowers it."""
#~     return entry.amount if entry.gave else -entry.amount
#~ 
#~ 
#~ # Money entries, newest first, each with the store's running balance.
#~ # Balances are built oldest first and the list is reversed at the end.
#~ def list_entries(db: Session, store_id: int | None) -> list[dict]:
#~     query = select(FinanceEntryRecord).order_by(FinanceEntryRecord.at, FinanceEntryRecord.id)
#~     if store_id is not None:
#~         query = query.where(FinanceEntryRecord.store_id == store_id)
#~     balances: dict[int, int] = {}
#~     rows = []
#~     for entry in db.scalars(query).all():
#~         balance = balances.get(entry.store_id, 0) + signed_amount(entry)
#~         balances[entry.store_id] = balance
#~         rows.append(finance_entry_json(entry, balance))
#~     return list(reversed(rows))
#~ 
#~ 
#~ # Saves an entry and returns it with the store's new balance.
#~ def add_entry(db: Session, payload: MoneyEntryInput, user: User) -> dict:
#~     if db.get(Store, payload.store_id) is None:
#~         raise HTTPException(status_code=404, detail="Store not found")
#~     entry = FinanceEntryRecord(store_id=payload.store_id, gave=payload.gave, amount=payload.amount,
#~                                note=payload.note.strip(), created_by=user.id)
#~     db.add(entry)
#~     db.commit()
#~     db.refresh(entry)
#~     all_entries = db.scalars(select(FinanceEntryRecord).where(FinanceEntryRecord.store_id == payload.store_id)
#~                              .order_by(FinanceEntryRecord.at, FinanceEntryRecord.id)).all()
#~     return finance_entry_json(entry, sum(signed_amount(e) for e in all_entries))
#~ 
#~ 
#~ # Balance per store, plus what the business will receive and what it owes.
#~ def summary(db: Session) -> dict:
#~     stores = db.scalars(select(Store).order_by(Store.name)).all()
#~     balances = {store.id: 0 for store in stores}
#~     for entry in db.scalars(select(FinanceEntryRecord)).all():
#~         balances[entry.store_id] = balances.get(entry.store_id, 0) + signed_amount(entry)
#~     rows = [{"store_id": str(store.id), "store_name": store.name, "balance": balances[store.id]} for store in stores]
#~     return {"will_get": sum(max(row["balance"], 0) for row in rows),
#~             "will_give": sum(max(-row["balance"], 0) for row in rows),
#~             "stores": rows}
#~ 
#~ 
#~ # All expenses, newest first.
#~ def list_expenses(db: Session) -> list[dict]:
#~     rows = db.scalars(select(ExpenseRecord).order_by(ExpenseRecord.at.desc(), ExpenseRecord.id.desc())).all()
#~     return [expense_json(item) for item in rows]
#~ 
#~ 
#~ # Saves one expense.
#~ def add_expense(db: Session, payload: ExpenseInput, user: User) -> dict:
#~     expense = ExpenseRecord(category=payload.category, amount=payload.amount, note=payload.note.strip(), created_by=user.id)
#~     db.add(expense)
#~     db.commit()
#~     db.refresh(expense)
#~     return expense_json(expense)
