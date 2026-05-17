from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Body, HTTPException, Query

router = APIRouter()

REAL_SAMPLE_SERVICES = [
    {
        "id": "svc_hotel_blue_orchid",
        "title": "Blue Orchid Residency",
        "description": "Business hotel near Sector 62 with breakfast, fast WiFi, and airport pickup support.",
        "category": "hotel",
        "price": 3200,
        "state": "Uttar Pradesh",
        "city": "Noida",
        "address": "Plot 14, Sector 62, Noida",
        "latitude": 28.6280,
        "longitude": 77.3649,
        "images": [
            "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800",
        ],
        "vendor_id": "vendor_blue_orchid",
        "vendor_name": "Blue Orchid Hospitality",
        "vendor_phone": "9810012456",
        "rating": 4.4,
        "review_count": 87,
        "is_approved": True,
        "is_active": True,
        "extra_fields": {
            "amenities": ["WiFi", "Breakfast", "Parking", "Room Service"],
            "check_in": "12:00 PM",
        },
        "created_at": "2026-05-11T09:30:00Z",
    },
    {
        "id": "svc_coaching_merit_path",
        "title": "Merit Path IAS Academy",
        "description": "Civil services coaching with answer writing batches, weekly tests, and interview mentoring.",
        "category": "coaching",
        "price": 48000,
        "state": "Delhi",
        "city": "New Delhi",
        "address": "22 B, Mukherjee Nagar, New Delhi",
        "latitude": 28.7006,
        "longitude": 77.2040,
        "images": [
            "https://images.unsplash.com/photo-1523240795612-9a054b0db644?w=800",
        ],
        "vendor_id": "vendor_merit_path",
        "vendor_name": "Merit Path Education",
        "vendor_phone": "9899123400",
        "rating": 4.7,
        "review_count": 143,
        "is_approved": False,
        "is_active": True,
        "extra_fields": {
            "test_series": ["GS Prelims", "CSAT", "Mains Answer Writing"],
            "batch_timings": ["08:00 AM", "05:00 PM"],
        },
        "created_at": "2026-05-15T14:00:00Z",
    },
]


@router.get("/")
def get_services(
    category: str | None = Query(default=None),
    city: str | None = Query(default=None),
):
    data = [
        service
        for service in REAL_SAMPLE_SERVICES
        if service.get("is_active", True)
    ]
    if category:
        normalized = category.strip().lower()
        data = [service for service in data if service["category"].lower() == normalized]
    if city:
        normalized_city = city.strip().lower()
        data = [service for service in data if service["city"].lower() == normalized_city]
    return {"data": data}

@router.post("/")
def create_service(payload: dict = Body(...)):
    service = {
        "id": str(uuid.uuid4()),
        "title": payload.get("title", "New Service"),
        "description": payload.get("description", ""),
        "category": payload.get("category", "service"),
        "price": payload.get("price", 0),
        "state": payload.get("state", ""),
        "city": payload.get("city", ""),
        "address": payload.get("address", ""),
        "latitude": payload.get("latitude", 0),
        "longitude": payload.get("longitude", 0),
        "images": payload.get("images", []),
        "vendor_id": payload.get("vendor_id", "vendor_manual"),
        "vendor_name": payload.get("vendor_name", "Manual Upload"),
        "vendor_phone": payload.get("vendor_phone", ""),
        "rating": payload.get("rating", 0),
        "review_count": payload.get("review_count", 0),
        "is_approved": payload.get("is_approved", False),
        "is_active": payload.get("is_active", True),
        "extra_fields": payload.get("extra_fields", {}),
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    REAL_SAMPLE_SERVICES.insert(0, service)
    return {"status": "success", "data": service}


@router.post("/{service_id}/approve")
def approve_service(service_id: str):
    service = next((item for item in REAL_SAMPLE_SERVICES if item["id"] == service_id), None)
    if service is None:
        raise HTTPException(status_code=404, detail="Service not found")

    service["is_approved"] = True
    service["is_active"] = True
    return {"status": "success", "data": service}


@router.post("/{service_id}/reject")
def reject_service(service_id: str):
    service = next((item for item in REAL_SAMPLE_SERVICES if item["id"] == service_id), None)
    if service is None:
        raise HTTPException(status_code=404, detail="Service not found")

    service["is_active"] = False
    return {"status": "success", "data": service}
