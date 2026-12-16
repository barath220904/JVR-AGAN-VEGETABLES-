# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ from pydantic import BaseModel, Field, field_validator
#~ 
#~ from app.models import BackupRecordModel, BusinessProfileRecord
#~ from app.utils.helpers import iso_datetime
#~ 
#~ 
#~ # Editable business details. Phone and GSTIN may be empty; language is english or tamil.
#~ class BusinessProfileInput(BaseModel):
#~     name: str = Field(min_length=1, max_length=120)
#~     owner_name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(default="", pattern=r"^(\d{10})?$")
#~     address: str = Field(default="", max_length=500)
#~     gstin: str = Field(default="", pattern=r"^([A-Za-z0-9]{15})?$")
#~     language: str = Field(default="english", pattern=r"^(english|tamil)$")
#~ 
#~     @field_validator("name", "owner_name")
#~     @classmethod
#~     def clean_required_text(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("This field cannot be blank")
#~         return value
#~ 
#~     @field_validator("gstin")
#~     @classmethod
#~     def normalize_gstin(cls, value: str) -> str:
#~         value = value.strip().upper()
#~         if value and (len(value) != 15 or not value.isalnum()):
#~             raise ValueError("GSTIN must contain 15 letters or digits")
#~         return value
#~ 
#~ 
#~ # Optional note stored with a manual backup.
#~ class BackupInput(BaseModel):
#~     note: str = Field(default="Manual backup", max_length=500)
#~ 
#~ 
#~ # The business profile as sent to the app.
#~ def business_profile_json(profile: BusinessProfileRecord) -> dict:
#~     return {"name": profile.name, "owner_name": profile.owner_name, "phone": profile.phone,
#~             "address": profile.address, "gstin": profile.gstin, "language": profile.language,
#~             "logo_url": profile.logo_url}
#~ 
#~ 
#~ # One backup history row as sent to the app.
#~ def backup_record_json(record: BackupRecordModel) -> dict:
#~     return {"id": record.id, "at": iso_datetime(record.at), "note": record.note,
#~             "outcome": record.outcome, "file_name": record.file_name}
