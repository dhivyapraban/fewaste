from typing import Optional
from fastapi import APIRouter, Depends, UploadFile, File, Form, HTTPException
from sqlalchemy.orm import Session
from app.database import get_db
from app.models import User, InferenceLog, InferenceMode
from app.schemas import ClassificationResult
from app.security import get_current_user_optional
from app.services.hugface_service import classify_ewaste_image
from app.services.geospatial_service import find_nearby_vendors

router = APIRouter(prefix="/inference", tags=["Cloud ML & Hugging Face Pipeline"])

@router.post("/classify", response_model=ClassificationResult)
async def classify_image(
    file: UploadFile = File(...),
    latitude: float = Form(12.9716),
    longitude: float = Form(77.5946),
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    if not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="File uploaded must be an image")

    contents = await file.read()
    
    # Run Cloud API Classification
    res = classify_ewaste_image(contents)

    # Save to inference_logs in PostgreSQL/PostGIS
    user_id = current_user.id if current_user else None
    loc_wkt = f"SRID=4326;POINT({longitude} {latitude})" if (latitude and longitude) else None
    
    log_entry = InferenceLog(
        user_id=user_id,
        detected_class=res["detected_class"],
        confidence_score=res["confidence_score"],
        mode=InferenceMode.CLOUD_API,
        inference_time_ms=res["inference_time_ms"],
        scan_location=loc_wkt,
        latitude=latitude,
        longitude=longitude
    )
    db.add(log_entry)
    
    # Increment user impact score if logged in
    if current_user:
        current_user.impact_score += 25
        
    db.commit()

    # Query nearby vendors matching recommended tier
    nearby_vendors = find_nearby_vendors(
        db=db,
        latitude=latitude,
        longitude=longitude,
        radius_km=50.0,
        tier=res["recommended_tier"]
    )

    return ClassificationResult(
        detected_class=res["detected_class"],
        confidence_score=res["confidence_score"],
        recommended_tier=res["recommended_tier"],
        tier_description=res["tier_description"],
        accepted_materials=res["accepted_materials"],
        inference_time_ms=res["inference_time_ms"],
        mode=InferenceMode.CLOUD_API,
        nearby_vendors=nearby_vendors
    )
