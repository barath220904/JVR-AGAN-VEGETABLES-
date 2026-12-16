from app.models import Store


# A store as sent to the app.
def store_json(store: Store) -> dict:
    return {"id": store.id, "name": store.name, "phone": store.phone}
