from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional
from datetime import datetime, timezone
import uuid

from app.core.database import get_db_session_optional
from app.api.v1.auth import get_current_user
from app.schemas.service import (
    ServiceCreate, ServiceResponse, ServiceUpdate, ServiceFilter,
    RoomCreate, ReviewCreate, ReviewResponse
)
from app.services.service_service import ServiceService
from app.utils.seed_data import SAMPLE_SERVICES

router = APIRouter()


def _user_value(user, key: str):
    if isinstance(user, dict):
        return user.get(key)
    return getattr(user, key, None)


def _normalize_dummy_service(service: dict) -> dict:
    extra_data = service.get("extra_data") or {}
    return {
        "id": service.get("id") or str(uuid.uuid4()),
        "type": service.get("type", "service"),
        "name": service.get("name", "Service"),
        "description": service.get("description"),
        "latitude": service.get("latitude", 0.0),
        "longitude": service.get("longitude", 0.0),
        "address": service.get("address", ""),
        "city": service.get("city", ""),
        "state": service.get("state"),
        "country": service.get("country", "India"),
        "pincode": service.get("pincode"),
        "phone": service.get("phone"),
        "email": service.get("email"),
        "website": service.get("website"),
        "owner_id": service.get("owner_id", "00000000-0000-0000-0000-000000000001"),
        "avg_rating": service.get("avg_rating", 0.0),
        "total_reviews": service.get("total_reviews", 0),
        "photos": service.get("photos") or extra_data.get("photos", []),
        "is_active": service.get("is_active", True),
        "is_featured": service.get("is_featured", False),
        "created_at": service.get("created_at", datetime.now(timezone.utc)),
    }


@router.get("/", response_model=List[ServiceResponse])
async def list_services(
    service_type: Optional[str] = Query(None),
    city: Optional[str] = Query(None),
    min_price: Optional[float] = Query(None),
    max_price: Optional[float] = Query(None),
    rating: Optional[float] = Query(None),
    lat: Optional[float] = Query(None),
    lng: Optional[float] = Query(None),
    radius: Optional[float] = Query(10),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """List services with filters."""
    try:
        service_service = ServiceService(db)
        filters = ServiceFilter(
            service_type=service_type,
            city=city,
            min_price=min_price,
            max_price=max_price,
            rating=rating,
            lat=lat,
            lng=lng,
            radius=radius
        )
        services = await service_service.get_services(filters, skip, limit)
        
        if services:
            return services
    except Exception as e:
        print(f"Error listing services: {e}")
    
    # Return dummy services
    filtered = SAMPLE_SERVICES.copy()
    if service_type:
        filtered = [s for s in filtered if s['type'] == service_type]
    if city:
        filtered = [s for s in filtered if city.lower() in s['city'].lower()]
    
    return [_normalize_dummy_service(item) for item in filtered[skip:skip + limit]]


@router.get("/search")
async def search_services(
    q: str = Query(..., min_length=2),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Search services."""
    try:
        service_service = ServiceService(db)
        results = await service_service.search_services(q)
        if results:
            return {"success": True, "data": results}
    except Exception as e:
        print(f"Error searching: {e}")
    
    # Search in dummy data
    query_lower = q.lower()
    results = [
        s for s in SAMPLE_SERVICES 
        if query_lower in s['name'].lower() 
        or query_lower in s['description'].lower()
        or query_lower in s['city'].lower()
    ]
    return {"success": True, "data": results}


@router.get("/nearby")
async def get_nearby_services(
    lat: float = Query(...),
    lng: float = Query(...),
    radius: float = Query(10),
    service_type: Optional[str] = Query(None),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get services near location."""
    try:
        service_service = ServiceService(db)
        services = await service_service.get_nearby_services(lat, lng, radius, service_type)
        if services:
            return {"success": True, "data": services}
    except Exception as e:
        print(f"Error getting nearby: {e}")
    
    # Return dummy nearby services
    nearby = SAMPLE_SERVICES.copy()
    if service_type:
        nearby = [s for s in nearby if s['type'] == service_type]
    return {"success": True, "data": nearby[:10]}


@router.get("/featured")
async def get_featured_services(
    limit: int = Query(10, ge=1, le=50),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get featured services."""
    try:
        service_service = ServiceService(db)
        services = await service_service.get_featured_services(limit)
        if services:
            return {"success": True, "data": services}
    except Exception as e:
        print(f"Error getting featured: {e}")
    
    # Return dummy featured
    featured = [s for s in SAMPLE_SERVICES if s.get('is_featured', False)]
    return {"success": True, "data": featured[:limit]}


@router.get("/trending")
async def get_trending_services(
    limit: int = Query(10, ge=1, le=50),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get trending services."""
    try:
        service_service = ServiceService(db)
        services = await service_service.get_trending_services(limit)
        if services:
            return {"success": True, "data": services}
    except Exception as e:
        print(f"Error getting trending: {e}")
    
    # Return dummy trending
    return {"success": True, "data": SAMPLE_SERVICES[:limit]}


@router.get("/{service_id}")
async def get_service(
    service_id: str,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get service by ID."""
    try:
        service_service = ServiceService(db)
        service = await service_service.get_service_by_id(service_id)
        if service:
            return {"success": True, "data": service}
    except Exception as e:
        print(f"Error getting service: {e}")
    
    # Find in dummy data
    service = next((s for s in SAMPLE_SERVICES if s['id'] == service_id), None)
    if service:
        return {"success": True, "data": service}
    
    raise HTTPException(status_code=404, detail="Service not found")


@router.post("/", response_model=ServiceResponse)
async def create_service(
    service_data: ServiceCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Create new service."""
    try:
        service_service = ServiceService(db)
        service = await service_service.create_service(
            service_data,
            current_user["id"] if isinstance(current_user, dict) else current_user.id,
        )
        return service
    except Exception as e:
        print(f"Error creating service: {e}")
        return {
            "id": str(uuid.uuid4()),
            "type": service_data.type,
            "name": service_data.name,
            "description": service_data.description,
            "latitude": service_data.latitude,
            "longitude": service_data.longitude,
            "address": service_data.address,
            "city": service_data.city,
            "state": service_data.state,
            "country": service_data.country,
            "pincode": service_data.pincode,
            "phone": service_data.phone,
            "email": service_data.email,
            "website": service_data.website,
            "owner_id": current_user["id"] if isinstance(current_user, dict) else current_user.id,
            "avg_rating": 0.0,
            "total_reviews": 0,
            "photos": service_data.photos or (service_data.extra_data or {}).get("photos", []),
            "price_range": service_data.price_range,
            "extra_data": service_data.extra_data or {},
            "status": "pending",
            "is_active": True,
            "is_featured": False,
            "created_at": datetime.now(timezone.utc),
        }


@router.put("/{service_id}", response_model=ServiceResponse)
async def update_service(
    service_id: str,
    service_data: ServiceUpdate,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Update service."""
    service_service = ServiceService(db)
    service = await service_service.update_service(service_id, service_data)
    if not service:
        raise HTTPException(status_code=404, detail="Service not found")
    return service


@router.delete("/{service_id}")
async def delete_service(
    service_id: str,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Delete service."""
    service_service = ServiceService(db)
    success = await service_service.delete_service(service_id)
    if not success:
        raise HTTPException(status_code=404, detail="Service not found")
    return {"message": "Service deleted successfully"}


@router.post("/{service_id}/approve", response_model=ServiceResponse)
async def approve_service(
    service_id: str,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Approve a pending service. Admin only."""
    if (_user_value(current_user, "role") or "").lower() != "admin":
        raise HTTPException(status_code=403, detail="Admin approval required")

    service_service = ServiceService(db)
    service = await service_service.approve_service(service_id)
    if not service:
        raise HTTPException(status_code=404, detail="Service not found")
    return service


@router.post("/{service_id}/reject", response_model=ServiceResponse)
async def reject_service(
    service_id: str,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Reject a pending service. Admin only."""
    if (_user_value(current_user, "role") or "").lower() != "admin":
        raise HTTPException(status_code=403, detail="Admin rejection required")

    service_service = ServiceService(db)
    service = await service_service.reject_service(service_id)
    if not service:
        raise HTTPException(status_code=404, detail="Service not found")
    return service


@router.post("/{service_id}/reviews")
async def add_review(
    service_id: str,
    review_data: ReviewCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Add review to service."""
    service_service = ServiceService(db)
    review = await service_service.add_review(
        service_id, 
        current_user["id"] if isinstance(current_user, dict) else current_user.id,
        review_data.rating, 
        review_data.comment
    )
    return review


@router.get("/{service_id}/rooms")
async def get_hotel_rooms(
    service_id: str,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get hotel rooms."""
    service_service = ServiceService(db)
    rooms = await service_service.get_hotel_rooms(service_id)
    return {"success": True, "data": rooms}


@router.post("/{service_id}/rooms")
async def add_room(
    service_id: str,
    room_data: RoomCreate,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Add room to hotel."""
    service_service = ServiceService(db)
    room = await service_service.add_room(service_id, room_data)
    return room
