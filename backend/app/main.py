# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """JVR Mandi API. Run from backend/ with: uvicorn app.main:app --reload
#~ 
#~ The schema is managed by Alembic: run `alembic upgrade head` before the first start.
#~ """
#~ import logging
#~ from contextlib import asynccontextmanager
#~ 
#~ from fastapi import FastAPI, Request
#~ from fastapi.responses import JSONResponse
#~ from sqlalchemy.exc import OperationalError
#~ 
#~ from app.api.router import api_router
#~ from app.core.config import get_settings
#~ from app.core.logging_config import configure_logging
#~ from app.database.connection import SessionLocal
#~ from app.services.auth_service import ensure_owner
#~ 
#~ logger = logging.getLogger("app.main")
#~ 
#~ 
#~ # Startup and shutdown hook that FastAPI runs around the whole server process.
#~ # Before the first request it makes sure the owner account from the environment exists.
#~ @asynccontextmanager
#~ async def lifespan(_app: FastAPI):
#~     with SessionLocal() as db:
#~         ensure_owner(db)
#~     logger.info("API started")
#~     yield
#~ 
#~ 
#~ # Turns a lost or unreachable database into a clear 503 reply instead of a raw 500.
#~ # The full error is logged on the server and never sent to the client.
#~ async def database_unavailable(request: Request, exc: OperationalError):
#~     logger.error("Database error on %s %s", request.method, request.url.path, exc_info=exc)
#~     return JSONResponse(status_code=503, content={"detail": "The database is unavailable. Please try again."})
#~ 
#~ 
#~ # Builds the FastAPI application: checks the settings, sets up logging,
#~ # registers the database error handler and mounts every /api/v1 route.
#~ # Raises RuntimeError at startup if a required setting is missing or unsafe.
#~ def create_app() -> FastAPI:
#~     settings = get_settings()
#~     settings.validate_for_api()
#~     configure_logging(settings.log_level)
#~     # The interactive API docs list every route, so they stay off unless ENABLE_DOCS=1 (development only).
#~     app = FastAPI(title="JVR Mandi Orders API", version="1.0.0", lifespan=lifespan, redoc_url=None,
#~                   docs_url="/docs" if settings.enable_docs else None,
#~                   openapi_url="/openapi.json" if settings.enable_docs else None)
#~     app.add_exception_handler(OperationalError, database_unavailable)
#~     app.include_router(api_router)
#~     return app
#~ 
#~ 
#~ # The object uvicorn serves (app.main:app).
#~ app = create_app()
