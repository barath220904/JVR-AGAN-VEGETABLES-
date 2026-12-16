# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # Sign-in routes. The logic is in app/services/auth_service.py.
#~ from fastapi import APIRouter, Request, status
#~ 
#~ from app.core.dependencies import Credentials, CurrentUser, Db
#~ from app.schemas.auth import Login, PhoneCheck, SetPin, WorkerRegistration
#~ from app.services import auth_service
#~ 
#~ router = APIRouter(prefix="/auth")
#~ 
#~ 
#~ # First login step: tells the app what to ask for next for this mobile number.
#~ @router.post("/check")
#~ def check_phone(payload: PhoneCheck, db: Db, request: Request):
#~     return auth_service.check_phone(db, payload, request)
#~ 
#~ 
#~ # Signs in with a password (owner) or a PIN (manager and worker) and returns a token.
#~ @router.post("/login")
#~ def login(payload: Login, db: Db, request: Request):
#~     return auth_service.login(db, payload, request)
#~ 
#~ 
#~ @router.post("/set-pin")
#~ def set_pin(payload: SetPin, db: Db, request: Request):
#~     """First sign-in for accounts the owner created: the person chooses their own PIN. Not allowed once a PIN exists."""
#~     return auth_service.set_pin(db, payload, request)
#~ 
#~ 
#~ # Lets a new mobile number join the team as a worker.
#~ @router.post("/register", status_code=status.HTTP_201_CREATED)
#~ def register_worker(payload: WorkerRegistration, db: Db, request: Request):
#~     return auth_service.register_worker(db, payload, request)
#~ 
#~ 
#~ # The signed-in user's own details; the app calls this to notice role changes.
#~ @router.get("/me")
#~ def me(db: Db, user: CurrentUser):
#~     return auth_service.me(db, user)
#~ 
#~ 
#~ # Revokes the current token so it cannot be used again.
#~ @router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
#~ def logout(credentials: Credentials, db: Db, user: CurrentUser):
#~     auth_service.logout(db, credentials.credentials)
#~ 
#~ 
#~ # Swaps a still valid token for a new one.
#~ @router.post("/refresh")
#~ def refresh_session(credentials: Credentials, db: Db, user: CurrentUser):
#~     return auth_service.refresh_session(db, credentials.credentials, user)
