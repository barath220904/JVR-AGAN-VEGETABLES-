# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Collects every versioned route under /api/v1."""
#~ from fastapi import APIRouter
#~ 
#~ from app.api.v1 import auth, finance, manager, orders, owner, reports, tasks, worker
#~ 
#~ api_router = APIRouter(prefix="/api/v1")
#~ for module in (auth, orders, tasks, worker, manager, owner, finance, reports):
#~     api_router.include_router(module.router)
