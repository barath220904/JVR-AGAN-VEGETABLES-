# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # End to end tests of the main flows through the HTTP API.
#~ from datetime import date, timedelta
#~ 
#~ from sqlalchemy.exc import OperationalError
#~ 
#~ from conftest import OWNER, bearer
#~ 
#~ API = "/api/v1"
#~ 
#~ 
#~ # A logged-out token must stop working.
#~ def test_owner_login_and_logout(client):
#~     assert client.post(f"{API}/auth/check", json={"phone": OWNER["phone"]}).json() == {"status": "owner_login"}
#~     headers = bearer(client.post(f"{API}/auth/login", json=OWNER).json()["token"])
#~     assert client.get(f"{API}/auth/me", headers=headers).json()["role"] == "owner"
#~     assert client.post(f"{API}/auth/logout", headers=headers).status_code == 204
#~     assert client.get(f"{API}/auth/me", headers=headers).status_code == 401
#~ 
#~ 
#~ # Refreshing replaces the token; the old one is rejected.
#~ def test_refresh_revokes_the_old_token(client):
#~     old = bearer(client.post(f"{API}/auth/login", json=OWNER).json()["token"])
#~     new = bearer(client.post(f"{API}/auth/refresh", headers=old).json()["token"])
#~     assert client.get(f"{API}/auth/me", headers=old).status_code == 401
#~     assert client.get(f"{API}/auth/me", headers=new).status_code == 200
#~ 
#~ 
#~ # Guessing is stopped by the rate limit.
#~ def test_repeated_wrong_passwords_are_blocked(client):
#~     codes = [client.post(f"{API}/auth/login", json={**OWNER, "password": "wrong"}).status_code for _ in range(6)]
#~     assert codes == [401] * 5 + [429]
#~ 
#~ 
#~ # The core journey: create an order, the worker packs it, the report counts it.
#~ def test_order_to_completed_task(client, people, order):
#~     assert order["number"] == "2485"
#~     [task] = client.get(f"{API}/worker/tasks", headers=people["worker"]).json()
#~     assert client.patch(f"{API}/worker/tasks/{task['id']}/complete", headers=people["worker"]).json()["packed"]
#~     item = f"{API}/order-items/{task['id']}"
#~     assert client.patch(item, json={"worker_id": None}, headers=people["owner"]).status_code == 409
#~     report = client.get(f"{API}/reports/day", headers=people["manager"]).json()
#~     assert (report["tasks_done"], report["kg_packed"]) == (1, 5.5)
#~ 
#~ 
#~ # The same store typed differently is not added twice.
#~ def test_store_names_ignore_case(client, people, order):
#~     body = {"store_name": "ANNA STORES", "pack_date": date.today().isoformat(), "items": [{"vegetable": "a", "kg": 1}]}
#~     assert client.post(f"{API}/orders", json=body, headers=people["owner"]).json()["store_id"] == order["store_id"]
#~     assert len(client.get(f"{API}/stores", headers=people["owner"]).json()) == 1
#~ 
#~ 
#~ # Orders cannot be dated in the past.
#~ def test_past_pack_date_is_rejected(client, people):
#~     body = {"store_name": "a", "pack_date": (date.today() - timedelta(days=2)).isoformat(),
#~             "items": [{"vegetable": "a", "kg": 1}]}
#~     assert client.post(f"{API}/orders", json=body, headers=people["owner"]).status_code == 422
#~ 
#~ 
#~ # Given and received money add up to the right balance.
#~ def test_finance_balance(client, people, order):
#~     for gave, amount in ((True, 3_000_000_000), (False, 200)):
#~         body = {"store_id": order["store_id"], "gave": gave, "amount": amount}
#~         assert client.post(f"{API}/finance/entries", json=body, headers=people["owner"]).status_code == 201
#~     assert client.get(f"{API}/finance/summary", headers=people["owner"]).json()["will_get"] == 2_999_999_800
#~ 
#~ 
#~ # A 500 character note plus the file size must still fit the column.
#~ def test_backup_with_longest_note(client, people):
#~     response = client.post(f"{API}/backups", json={"note": "n" * 500}, headers=people["owner"])
#~     assert response.status_code == 201 and response.json()["outcome"] == "success"
#~ 
#~ 
#~ # A removed person's mobile number can be used again.
#~ def test_removing_a_worker_frees_the_number(client, people):
#~     assert client.delete(f"{API}/workers/{people['worker_id']}", headers=people["owner"]).status_code == 204
#~     assert client.get(f"{API}/auth/me", headers=people["worker"]).status_code == 403
#~     assert client.post(f"{API}/auth/check", json={"phone": "9000000001"}).json() == {"status": "unknown"}
#~ 
#~ 
#~ # A lost database gives a clear error, not a crash.
#~ def test_database_outage_returns_503(client, people, monkeypatch):
#~     def fail(db):
#~         raise OperationalError("select 1", {}, Exception("down"))
#~     monkeypatch.setattr("app.services.order_service.list_orders", fail)
#~     assert client.get(f"{API}/orders", headers=people["owner"]).status_code == 503
