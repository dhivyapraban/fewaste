import enum
import uuid
from datetime import datetime
from sqlalchemy import Column, String, Integer, Numeric, DateTime, ForeignKey, Enum as SQLEnum, JSON, Float
from sqlalchemy.dialects.postgresql import UUID
from geoalchemy2 import Geography
from app.database import Base, is_sqlite, has_postgis

class VendorTier(str, enum.Enum):
    PRIMARY = "primary"
    SECONDARY = "secondary"
    TERTIARY = "tertiary"

class ThemePreference(str, enum.Enum):
    LIGHT = "light"
    DARK = "dark"
    SYSTEM = "system"

class InferenceMode(str, enum.Enum):
    EDGE_TFLITE = "edge_tflite"
    CLOUD_API = "cloud_api"

# Helper for String-based UUID on SQLite vs Native UUID on Postgres
UUIDType = String(36) if is_sqlite() else UUID(as_uuid=True)

class User(Base):
    __tablename__ = "users"

    id = Column(UUIDType, primary_key=True, default=lambda: str(uuid.uuid4()))
    email = Column(String(255), unique=True, nullable=False, index=True)
    hashed_password = Column(String(255), nullable=True)
    oauth_provider = Column(String(50), nullable=True)
    oauth_id = Column(String(255), nullable=True)
    impact_score = Column(Integer, default=0)
    theme = Column(SQLEnum(ThemePreference), default=ThemePreference.SYSTEM)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)

class Vendor(Base):
    __tablename__ = "vendors"

    id = Column(UUIDType, primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(255), nullable=False)
    tier = Column(SQLEnum(VendorTier), nullable=False)
    accepted_materials = Column(JSON, nullable=True)
    location = Column(Geography(geometry_type='POINT', srid=4326), nullable=True) if has_postgis() else Column(String, nullable=True)
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    address = Column(String, nullable=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)

class InferenceLog(Base):
    __tablename__ = "inference_logs"

    id = Column(UUIDType, primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(UUIDType, ForeignKey("users.id", ondelete="SET NULL"), nullable=True)
    detected_class = Column(String(100), nullable=False)
    confidence_score = Column(Numeric(5, 4), nullable=False)
    mode = Column(SQLEnum(InferenceMode), nullable=False)
    inference_time_ms = Column(Integer, nullable=True)
    scan_location = Column(Geography(geometry_type='POINT', srid=4326), nullable=True) if has_postgis() else Column(String, nullable=True)
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
