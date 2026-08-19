from typing import Optional, List
from uuid import UUID
from datetime import datetime
from pydantic import BaseModel, EmailStr, ConfigDict
from app.models import VendorTier, ThemePreference, InferenceMode

# User Schemas
class UserRegister(BaseModel):
    email: EmailStr
    password: str

class UserLogin(BaseModel):
    email: EmailStr
    password: str

class OAuthLogin(BaseModel):
    provider: str
    oauth_id: str
    email: EmailStr

class ThemeUpdate(BaseModel):
    theme: ThemePreference

class UserResponse(BaseModel):
    id: UUID
    email: str
    impact_score: int
    theme: ThemePreference
    oauth_provider: Optional[str] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)

class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserResponse

# Vendor Schemas
class VendorBase(BaseModel):
    name: str
    tier: VendorTier
    accepted_materials: List[str]
    address: str
    latitude: float
    longitude: float

class VendorResponse(VendorBase):
    id: UUID
    distance_km: Optional[float] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)

# Inference Log Schemas
class InferenceLogCreate(BaseModel):
    detected_class: str
    confidence_score: float
    mode: InferenceMode
    inference_time_ms: int
    latitude: Optional[float] = None
    longitude: Optional[float] = None

class InferenceLogResponse(BaseModel):
    id: UUID
    user_id: Optional[UUID] = None
    detected_class: str
    confidence_score: float
    mode: InferenceMode
    inference_time_ms: Optional[int] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)

# Classification Result Schema
class ClassificationResult(BaseModel):
    detected_class: str
    confidence_score: float
    recommended_tier: VendorTier
    tier_description: str
    accepted_materials: List[str]
    inference_time_ms: int
    mode: InferenceMode
    nearby_vendors: List[VendorResponse] = []
