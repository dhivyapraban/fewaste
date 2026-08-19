import math
from typing import List, Optional
from sqlalchemy.orm import Session
from sqlalchemy import text
from app.database import is_sqlite, has_postgis
from app.models import Vendor, VendorTier
from app.schemas import VendorResponse

def haversine_distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Calculate Great Circle distance in km between two GPS points."""
    R = 6371.0
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (math.sin(dlat / 2) ** 2 +
         math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(dlon / 2) ** 2)
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return round(R * c, 2)

def find_nearby_vendors(
    db: Session,
    latitude: float,
    longitude: float,
    radius_km: float = 50.0,
    tier: Optional[VendorTier] = None
) -> List[VendorResponse]:
    """
    Query vendors near (latitude, longitude) using PostGIS ST_DWithin / ST_Distance
    or Haversine formula.
    """
    vendors_out: List[VendorResponse] = []

    if has_postgis():
        try:
            query_sql = """
                SELECT id, name, tier, accepted_materials, address, latitude, longitude, created_at,
                       ST_Distance(
                           location, 
                           ST_SetSRID(ST_MakePoint(:lon, :lat), 4326)::geography
                       ) / 1000.0 AS distance_km
                FROM vendors
                WHERE ST_DWithin(
                    location, 
                    ST_SetSRID(ST_MakePoint(:lon, :lat), 4326)::geography, 
                    :radius_meters
                )
            """
            params = {
                "lat": latitude,
                "lon": longitude,
                "radius_meters": radius_km * 1000.0
            }
            if tier:
                query_sql += " AND tier = :tier"
                params["tier"] = tier.value if hasattr(tier, "value") else str(tier)

            query_sql += " ORDER BY distance_km ASC;"
            
            results = db.execute(text(query_sql), params).fetchall()
            for row in results:
                v_dict = {
                    "id": row.id,
                    "name": row.name,
                    "tier": row.tier,
                    "accepted_materials": row.accepted_materials or [],
                    "address": row.address or "",
                    "latitude": row.latitude if row.latitude is not None else latitude,
                    "longitude": row.longitude if row.longitude is not None else longitude,
                    "distance_km": round(float(row.distance_km), 2),
                    "created_at": row.created_at
                }
                vendors_out.append(VendorResponse(**v_dict))
            return vendors_out
        except Exception as e:
            print(f"[PostGIS Query Fallback to ORM/Haversine] {e}")

    # Fallback / SQLite mode
    query = db.query(Vendor)
    if tier:
        query = query.filter(Vendor.tier == tier)
    all_vendors = query.all()

    for v in all_vendors:
        v_lat = v.latitude if v.latitude is not None else 12.9716
        v_lng = v.longitude if v.longitude is not None else 77.5946
        dist = haversine_distance_km(latitude, longitude, v_lat, v_lng)
        if dist <= radius_km:
            v_resp = VendorResponse(
                id=v.id,
                name=v.name,
                tier=v.tier,
                accepted_materials=v.accepted_materials or [],
                address=v.address or "",
                latitude=v_lat,
                longitude=v_lng,
                distance_km=dist,
                created_at=v.created_at
            )
            vendors_out.append(v_resp)
    
    vendors_out.sort(key=lambda x: x.distance_km or 0.0)
    return vendors_out
