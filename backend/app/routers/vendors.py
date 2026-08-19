import uuid
from typing import List, Optional
from fastapi import APIRouter, Depends, Query, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import text
from app.database import get_db
from app.models import Vendor, VendorTier
from app.schemas import VendorResponse, VendorBase
from app.services.geospatial_service import find_nearby_vendors

router = APIRouter(prefix="/vendors", tags=["Recycling Vendors & OpenStreetMap Routing"])

SAMPLE_VENDORS = [
    # Primary Recyclers (Triage & Pre-processing)
    {
        "name": "EcoTriage Primary E-Waste Hub",
        "tier": VendorTier.PRIMARY,
        "accepted_materials": ["Whole Laptops", "Monitors", "Desktop Towers", "Bulk Plastics", "Intact PCBs"],
        "address": "102 Eco Green Industrial Park, Sector 4",
        "latitude": 12.9716,
        "longitude": 77.5946
    },
    {
        "name": "CleanEarth Primary Disassembly Center",
        "tier": VendorTier.PRIMARY,
        "accepted_materials": ["Smartphones", "Televisions", "Printers", "Server Racks"],
        "address": "88 Resource Way, Technology Zone",
        "latitude": 12.9800,
        "longitude": 77.6100
    },
    # Secondary Recyclers (Mechanical Reduction)
    {
        "name": "MetalRecovery Secondary Shredding Plant",
        "tier": VendorTier.SECONDARY,
        "accepted_materials": ["Motherboards", "RAM Sticks", "Hard Drives", "Power Supplies", "Copper Cables"],
        "address": "45 Magnetic Separation Blvd, North Heavy Metal District",
        "latitude": 12.9550,
        "longitude": 77.5750
    },
    {
        "name": "CircuitShred Secondary Metals & PCB Concentrator",
        "tier": VendorTier.SECONDARY,
        "accepted_materials": ["Stripped PCBs", "Power Supplies", "Lithium Batteries", "Ferrous Scraps"],
        "address": "302 Eddy Current Industrial Zone",
        "latitude": 12.9400,
        "longitude": 77.6200
    },
    # Tertiary Recyclers (Refining)
    {
        "name": "Aureus Precious Metals Refinery (Tertiary)",
        "tier": VendorTier.TERTIARY,
        "accepted_materials": ["PCB Concentrate", "Gold-Finger Pins", "IC Scraps", "High-Grade Precious Metal Powder"],
        "address": "1 Refined Metals Complex, Chemical Metallurgy Enclave",
        "latitude": 12.9600,
        "longitude": 77.6500
    },
    {
        "name": "Verde Smelting & Hydro-Metallurgical Refinery",
        "tier": VendorTier.TERTIARY,
        "accepted_materials": ["PCB Concentrate Scraps", "Gold/Palladium IC Chips", "Pure Copper Anodes"],
        "address": "900 Metallurgical Tech Park",
        "latitude": 12.9900,
        "longitude": 77.5600
    }
]

@router.get("/nearby", response_model=List[VendorResponse])
def get_nearby_vendors(
    latitude: float = Query(..., description="User latitude"),
    longitude: float = Query(..., description="User longitude"),
    radius_km: float = Query(50.0, description="Search radius in kilometers"),
    tier: Optional[VendorTier] = Query(None, description="Filter by Primary, Secondary, or Tertiary tier"),
    db: Session = Depends(get_db)
):
    vendors = find_nearby_vendors(
        db=db,
        latitude=latitude,
        longitude=longitude,
        radius_km=radius_km,
        tier=tier
    )
    return vendors

@router.get("", response_model=List[VendorResponse])
def list_vendors(db: Session = Depends(get_db)):
    vendors = db.query(Vendor).all()
    results = []
    for v in vendors:
        v_dict = {
            "id": v.id,
            "name": v.name,
            "tier": v.tier,
            "accepted_materials": v.accepted_materials or [],
            "address": v.address or "",
            "latitude": v.latitude if v.latitude is not None else 12.9716,
            "longitude": v.longitude if v.longitude is not None else 77.5946,
            "distance_km": 0.0,
            "created_at": v.created_at
        }
        results.append(VendorResponse(**v_dict))
    return results

@router.post("/seed")
def seed_sample_vendors(db: Session = Depends(get_db)):
    count = 0
    for v_data in SAMPLE_VENDORS:
        existing = db.query(Vendor).filter(Vendor.name == v_data["name"]).first()
        if not existing:
            lat = v_data["latitude"]
            lng = v_data["longitude"]
            
            vendor_id = str(uuid.uuid4())
            # PostGIS ST_SetSRID / ST_MakePoint for Geography location column
            loc_wkt = f"SRID=4326;POINT({lng} {lat})"
            
            vendor = Vendor(
                id=vendor_id,
                name=v_data["name"],
                tier=v_data["tier"],
                accepted_materials=v_data["accepted_materials"],
                location=loc_wkt,
                latitude=lat,
                longitude=lng,
                address=v_data["address"]
            )
            db.add(vendor)
            count += 1

    db.commit()
    return {"message": f"Successfully seeded {count} new sample e-waste vendors across Primary, Secondary, and Tertiary tiers."}
