# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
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
#~ # Hasher used for both the owner's password and the four digit PINs.
#~ password_hash = PasswordHash.recommended()
#~ 
#~ 
#~ # Creates a signed token for one user.
#~ # "sub" is the user id, "jti" is a unique id so this exact token can be revoked
#~ # on logout, and "exp" is when it stops working.
#~ def create_access_token(user_id: int) -> str:
#~     settings = get_settings()
#~     claims = {"sub": str(user_id), "jti": str(uuid4()), "exp": utc_now() + timedelta(hours=settings.token_hours)}
#~     return jwt.encode(claims, settings.jwt_secret, algorithm=settings.jwt_algorithm)
#~ 
#~ 
#~ # Verifies the signature and expiry and returns the claims.
#~ # Raises a jwt.PyJWTError subclass if the token cannot be trusted.
#~ def decode_token(token: str) -> dict:
#~     settings = get_settings()
#~     return jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
#~ 
#~ 
#~ # Recent request times for each rate limit key, for example "login:1.2.3.4".
#~ HITS: dict[str, list[datetime]] = {}
#~ 
#~ 
#~ # Returns True when "key" already has "limit" hits inside "window".
#~ # With record=False it only looks, without counting this call as a hit.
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
#~ # Address of the caller, used to rate limit per device or network.
#~ def client_ip(request: Request) -> str:
#~     # Behind a proxy, start uvicorn with --proxy-headers so this is the real client address.
#~     return request.client.host if request.client else "unknown"
#~ 
#~ 
#~ # Replies 429 when one address repeats an action too often.
#~ def throttle(request: Request, action: str, limit: int, window: timedelta) -> None:
#~     if too_many(f"{action}:{client_ip(request)}", limit, window):
#~         raise HTTPException(status_code=429, detail="Too many requests. Try again in a few minutes.")
