# BACKEND DISABLED FOR NOW: every line below is commented out with the prefix "#~ ".
#~ # Request bodies for sign-in. FastAPI rejects a bad value with 422 before any code runs.
#~ from pydantic import BaseModel, Field, field_validator
#~ 
#~ 
#~ # Mobile number plus password (owner) or PIN (manager and worker).
#~ class Login(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     password: str = ""
#~ 
#~ 
#~ # A new 4 to 6 digit PIN for an account that has none.
#~ class SetPin(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     pin: str = Field(pattern=r"^\d{4,6}$")
#~ 
#~ 
#~ # First login step: only the mobile number.
#~ class PhoneCheck(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~ 
#~ 
#~ # A new worker joining. The name is trimmed and may not be blank.
#~ class WorkerRegistration(BaseModel):
#~     name: str = Field(min_length=1, max_length=100)
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     pin: str = Field(pattern=r"^\d{4,6}$")
#~ 
#~     @field_validator("name")
#~     @classmethod
#~     def clean_name(cls, value: str) -> str:
#~         value = value.strip()
#~         if not value:
#~             raise ValueError("Name cannot be blank")
#~         return value
