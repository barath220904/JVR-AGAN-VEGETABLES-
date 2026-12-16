# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Collects every versioned route under /api/v1."""
#~ from fastapi import APIRouter
#~ 
#~ from app.api.v1 import auth, finance, manager, orders, owner, reports, tasks, worker
#~ 
#~ # Each module under v1 owns its own paths; this joins them under one prefix.
#~ api_router = APIRouter(prefix="/api/v1")
#~ for module in (auth, orders, tasks, worker, manager, owner, finance, reports):
#~     api_router.include_router(module.router)
