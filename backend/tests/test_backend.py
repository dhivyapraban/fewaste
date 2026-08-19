import pytest
from fastapi.testclient import TestClient
from app.main import app
from app.database import init_db, SessionLocal
from app.routers.vendors import seed_sample_vendors

init_db()
db = SessionLocal()
seed_sample_vendors(db)
db.close()

client = TestClient(app)

def test_root():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["status"] == "online"

def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"

def test_auth_and_user_flow():
    reg_payload = {"email": "eco_warrior@fewaste.com", "password": "SecurePassword123!"}
    res = client.post("/api/v1/auth/register", json=reg_payload)
    assert res.status_code in [200, 400]
    
    login_res = client.post("/api/v1/auth/login", json=reg_payload)
    assert login_res.status_code == 200
    data = login_res.json()
    assert "access_token" in data
    token = data["access_token"]

    headers = {"Authorization": f"Bearer {token}"}
    me_res = client.get("/api/v1/users/me", headers=headers)
    assert me_res.status_code == 200
    assert me_res.json()["email"] == "eco_warrior@fewaste.com"

def test_vendor_spatial_query():
    res = client.get("/api/v1/vendors/nearby?latitude=12.9716&longitude=77.5946&radius_km=50")
    assert res.status_code == 200
    vendors = res.json()
    assert isinstance(vendors, list)
    assert len(vendors) > 0

def test_inference_logs():
    res = client.get("/api/v1/logs")
    assert res.status_code == 200
    logs = res.json()
    assert isinstance(logs, list)
    assert len(logs) > 0
