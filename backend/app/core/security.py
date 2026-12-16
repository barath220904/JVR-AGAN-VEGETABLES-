# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ """Password hashing, access tokens and rate limiting."""
#~ from datetime import datetime, timedelta
#~ from uuid import uuid4
#~ 
#~ import jwt
#~ from fastapi import HTTPException, Request
#~ from pwdlib import PasswordHash
#~ 
#~ from app.core.config import get_settings
#~ from app.utils.helpers import utc_now
#~ 
#~ password_hash = PasswordHash.recommended()
#~ 
#~ 
#~ def create_access_token(user_id: int) -> str:
#~     settings = get_settings()
#~     claims = {"sub": str(user_id), "jti": str(uuid4()), "exp": utc_now() + timedelta(hours=settings.token_hours)}
#~     return jwt.encode(claims, settings.jwt_secret, algorithm=settings.jwt_algorithm)
#~ 
#~ 
#~ def decode_token(token: str) -> dict:
#~     settings = get_settings()
#~     return jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
#~ 
#~ 
#~ HITS: dict[str, list[datetime]] = {}
#~ 
#~ 
#~ def too_many(key: str, limit: int, window: timedelta, record: bool = True) -> bool:
#~     """In-memory sliding window (resets on restart; use a shared store if you run several servers)."""
#~     now = utc_now()
#~     recent = [t for t in HITS.get(key, []) if now - t < window]
#~     if len(recent) >= limit:
#~         HITS[key] = recent
#~         return True
#~     if record:
#~         recent.append(now)
#~     HITS[key] = recent
#~     if len(HITS) > 10000:  # keep memory bounded
#~         for k in [k for k, v in HITS.items() if not v or now - v[-1] > timedelta(hours=1)]:
#~             HITS.pop(k, None)
#~     return False
#~ 
#~ 
#~ def client_ip(request: Request) -> str:
#~     # Behind a proxy, start uvicorn with --proxy-headers so this is the real client address.
#~     return request.client.host if request.client else "unknown"
#~ 
#~ 
#~ def throttle(request: Request, action: str, limit: int, window: timedelta) -> None:
#~     if too_many(f"{action}:{client_ip(request)}", limit, window):
#~         raise HTTPException(status_code=429, detail="Too many requests. Try again in a few minutes.")
