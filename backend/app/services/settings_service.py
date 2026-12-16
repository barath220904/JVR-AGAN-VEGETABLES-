# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ """Business profile."""
#~ from sqlalchemy import select
#~ from sqlalchemy.orm import Session
#~ 
#~ from app.models import BusinessProfileRecord, User
#~ from app.schemas.settings import BusinessProfileInput, business_profile_json
#~ 
#~ 
#~ # The single business profile row (id 1), created on first use.
#~ def _get_profile(db: Session, user: User) -> BusinessProfileRecord:
#~     profile = db.get(BusinessProfileRecord, 1)
#~     if profile is None:
#~         owner = db.scalar(select(User).where(User.role == "owner", User.active.is_(True)))
#~         profile = BusinessProfileRecord(id=1, name="JVR Agan Vegetables", owner_name=owner.name if owner else user.name)
#~         db.add(profile)
#~         db.commit()
#~         db.refresh(profile)
#~     return profile
#~ 
#~ 
#~ # The business profile.
#~ def get_business(db: Session, user: User) -> dict:
#~     return business_profile_json(_get_profile(db, user))
#~ 
#~ 
#~ # Saves the profile and renames the owner's account to the new owner name.
#~ def update_business(db: Session, payload: BusinessProfileInput, user: User) -> dict:
#~     profile = _get_profile(db, user)
#~     profile.name = payload.name.strip()
#~     profile.owner_name = payload.owner_name.strip()
#~     profile.phone = payload.phone
#~     profile.address = payload.address.strip()
#~     profile.gstin = payload.gstin.upper()
#~     profile.language = payload.language
#~     owner_account = db.get(User, user.id)
#~     if owner_account:
#~         owner_account.name = profile.owner_name
#~     db.commit()
#~     return business_profile_json(profile)
