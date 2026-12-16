# BACKEND DISABLED: delete this line and the "#~ " prefix on every other line to switch it back on.
#~ from pydantic import BaseModel, Field, field_validator
#~ 
#~ 
#~ class Login(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     password: str = ""
#~ 
#~ 
#~ class SetPin(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~     pin: str = Field(pattern=r"^\d{4,6}$")
#~ 
#~ 
#~ class PhoneCheck(BaseModel):
#~     phone: str = Field(pattern=r"^\d{10}$")
#~ 
#~ 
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
