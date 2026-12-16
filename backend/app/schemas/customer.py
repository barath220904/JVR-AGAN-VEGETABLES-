from app.models import Store


def store_json(store: Store) -> dict:
    return {"id": store.id, "name": store.name, "phone": store.phone}
