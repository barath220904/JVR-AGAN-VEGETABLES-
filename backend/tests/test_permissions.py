# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Every protected route, checked for each role."""
#~ import pytest
#~ 
#~ ALL = {"owner", "manager", "worker"}
#~ STAFF = {"owner", "manager"}
#~ OWNER = {"owner"}
#~ WORKER = {"worker"}
#~ ORDER = {"store_name": "a", "pack_date": "2000-01-01", "items": [{"vegetable": "a", "kg": 1}]}
#~ PERSON = {"name": "Z", "phone": "9000000009"}
#~ 
#~ # (method, route, allowed roles, body). Id 999 does not exist, so allowed calls change nothing important.
#~ # Each route with the roles allowed to call it and a sample body.
#~ ROUTES = [
#~     ("GET", "/auth/me", ALL, None),
#~     ("GET", "/orders", STAFF, None),
#~     ("GET", "/orders/{order_id}", STAFF, None),
#~     ("POST", "/orders", STAFF, ORDER),
#~     ("DELETE", "/orders/{order_id}", OWNER, None),
#~     ("GET", "/stores", STAFF, None),
#~     ("PATCH", "/order-items/{item_id}", STAFF, {"worker_id": None}),
#~     ("GET", "/worker/tasks", WORKER, None),
#~     ("PATCH", "/worker/tasks/{item_id}/complete", WORKER, None),
#~     ("GET", "/worker/team", WORKER, None),
#~     ("GET", "/worker/notifications", WORKER, None),
#~     ("GET", "/worker/profile", WORKER, None),
#~     ("GET", "/workers", STAFF, None),
#~     ("POST", "/workers", OWNER, PERSON),
#~     ("PATCH", "/workers/{worker_id}", OWNER, PERSON),
#~     ("DELETE", "/workers/{worker_id}", OWNER, None),
#~     ("POST", "/workers/{worker_id}/reset-pin", OWNER, None),
#~     ("GET", "/settings/business", ALL, None),
#~     ("PUT", "/settings/business", OWNER, {"name": "a", "owner_name": "b"}),
#~     ("GET", "/backups", OWNER, None),
#~     ("POST", "/backups", OWNER, {}),
#~     ("GET", "/finance/entries", OWNER, None),
#~     ("POST", "/finance/entries", OWNER, {"store_id": 999, "gave": True, "amount": 1}),
#~     ("GET", "/finance/summary", OWNER, None),
#~     ("GET", "/finance/expenses", OWNER, None),
#~     ("POST", "/finance/expenses", OWNER, {"category": "rent", "amount": 1}),
#~     ("GET", "/reports/day", STAFF, None),
#~     ("GET", "/reports/month", STAFF, None),
#~     ("GET", "/stats/day-totals", STAFF, None),
#~     ("GET", "/stats/worker-totals", STAFF, None),
#~ ]
#~ # Public sign-in routes, and the two session routes covered in test_api.py.
#~ # Sign-in routes, which are open and so are not in the table.
#~ UNLISTED = {("POST", f"/auth/{name}") for name in ("check", "login", "set-pin", "register", "logout", "refresh")}
#~ 
#~ 
#~ # Fails when a new route is added without deciding who may use it.
#~ def test_every_route_is_listed():
#~     from app.api.router import api_router
#~     from app.main import app
#~     paths = app.openapi()["paths"]
#~     registered = {(method.upper(), path.removeprefix(api_router.prefix)) for path, item in paths.items() for method in item}
#~     assert registered == {(method, path) for method, path, _, _ in ROUTES} | UNLISTED
#~ 
#~ 
#~ # Allowed roles get through the permission check; others get 403.
#~ @pytest.mark.parametrize("method,path,allowed,body", ROUTES, ids=[f"{m} {p}" for m, p, _, _ in ROUTES])
#~ def test_role_access(client, people, method, path, allowed, body):
#~     url = "/api/v1" + path.format(order_id=999, item_id=999, worker_id=999)
#~     assert client.request(method, url, json=body).status_code == 401
#~     for role in sorted(ALL):
#~         status = client.request(method, url, json=body, headers=people[role]).status_code
#~         if role in allowed:
#~             assert status not in (401, 403) and status < 500, f"{role} should be allowed, got {status}"
#~         else:
#~             assert status == 403, f"{role} should be refused, got {status}"
