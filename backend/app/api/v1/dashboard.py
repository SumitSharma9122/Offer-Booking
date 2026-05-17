from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import func, select
from typing import List

from app.core.database import get_db_session_optional
from app.core import dev_store
from app.api.v1.auth import get_current_user
from app.models.notification import Notification
from app.models.service import Service
from app.models.user import User
from app.services.service_service import ServiceService
from app.services.booking_service import BookingService
from app.schemas.service import ServiceResponse
from app.schemas.common import DashboardStats
from app.schemas.service import ServiceFilter
from app.utils.seed_data import (
    SAMPLE_SERVICES, SAMPLE_OFFERS, SAMPLE_CATEGORIES
)

router = APIRouter()


def _value(item, key: str, default=None):
    if isinstance(item, dict):
        return item.get(key, default)
    return getattr(item, key, default)


def _isoformat(value) -> str | None:
    if isinstance(value, datetime):
        return value.isoformat()
    return None if value is None else str(value)


def _serialize_service(service, booking_count: int) -> dict:
    return {
        "id": str(_value(service, "id", "")),
        "name": _value(service, "name", "Service"),
        "type": _value(service, "type", "service"),
        "city": _value(service, "city", ""),
        "price_range": _value(service, "price_range"),
        "status": _value(service, "status", "approved"),
        "is_active": bool(_value(service, "is_active", True)),
        "avg_rating": float(_value(service, "avg_rating", 0) or 0),
        "total_reviews": int(_value(service, "total_reviews", 0) or 0),
        "photos": _value(service, "photos", []) or [],
        "created_at": _isoformat(_value(service, "created_at")),
        "booking_count": booking_count,
    }


def _serialize_booking(booking) -> dict:
    guest_details = _value(booking, "guest_details", {}) or {}
    return {
        "id": str(_value(booking, "id", "")),
        "booking_number": _value(booking, "booking_number"),
        "booking_type": _value(booking, "booking_type", "service"),
        "item_name": _value(booking, "item_name")
        or _value(booking, "service_name")
        or "Service",
        "service_id": _value(booking, "service_id"),
        "status": _value(booking, "status", "pending"),
        "payment_status": _value(booking, "payment_status", "pending"),
        "total_amount": float(_value(booking, "total_amount", 0) or 0),
        "guest_count": guest_details.get("guests")
        if isinstance(guest_details, dict)
        else 1,
        "created_at": _isoformat(_value(booking, "created_at")),
        "start_date": _isoformat(_value(booking, "start_date")),
        "user_id": _value(booking, "user_id"),
        "user_name": _value(booking, "user_name"),
    }


def _build_service_mix(services: list) -> dict[str, int]:
    mix = {
        "hotel": 0,
        "coaching": 0,
        "doctor": 0,
        "pg": 0,
        "library": 0,
        "deal": 0,
    }

    for service in services:
        service_type = (_value(service, "type", "") or "").lower()
        if service_type in mix:
            mix[service_type] += 1
    return mix


def _build_panel_response(
    *,
    role: str,
    services: list,
    bookings: list,
    unread_notifications: int,
) -> dict:
    bookings_by_service: dict[str, int] = {}
    for booking in bookings:
        service_id = _value(booking, "service_id")
        if service_id:
            key = str(service_id)
            bookings_by_service[key] = bookings_by_service.get(key, 0) + 1

    total_services = len(services)
    active_services = len(
        [service for service in services if bool(_value(service, "is_active", True))]
    )
    total_bookings = len(bookings)
    confirmed_bookings = len(
        [booking for booking in bookings if _value(booking, "status") == "confirmed"]
    )
    pending_bookings = len(
        [booking for booking in bookings if _value(booking, "status") == "pending"]
    )
    paid_bookings = len(
        [booking for booking in bookings if _value(booking, "payment_status") == "paid"]
    )
    unique_customers = len(
        {
            str(_value(booking, "user_id"))
            for booking in bookings
            if _value(booking, "user_id") is not None
        }
    )
    total_revenue = round(
        sum(
            float(_value(booking, "total_amount", 0) or 0)
            for booking in bookings
            if _value(booking, "payment_status") == "paid"
        ),
        2,
    )

    sorted_services = sorted(
        services,
        key=lambda service: _value(service, "created_at") or datetime.min,
        reverse=True,
    )
    sorted_bookings = sorted(
        bookings,
        key=lambda booking: _value(booking, "created_at") or datetime.min,
        reverse=True,
    )

    return {
        "role": role,
        "scope_label": "Platform control center"
        if role == "admin"
        else "Owner control center",
        "summary": {
            "total_services": total_services,
            "active_services": active_services,
            "total_bookings": total_bookings,
            "confirmed_bookings": confirmed_bookings,
            "pending_bookings": pending_bookings,
            "paid_bookings": paid_bookings,
            "unique_customers": unique_customers,
            "unread_notifications": unread_notifications,
            "total_revenue": total_revenue,
        },
        "service_mix": _build_service_mix(services),
        "services": [
            _serialize_service(
                service,
                bookings_by_service.get(str(_value(service, "id", "")), 0),
            )
            for service in sorted_services[:8]
        ],
        "recent_bookings": [
            _serialize_booking(booking) for booking in sorted_bookings[:8]
        ],
    }


@router.get("/stats", response_model=DashboardStats)
async def get_dashboard_stats(
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get dashboard statistics."""
    try:
        service_service = ServiceService(db)
        
        # Try to get from database
        all_services = await service_service.get_services(
            skip=0, 
            limit=1000, 
            filters=ServiceFilter()
        )
        
        if all_services:
            total_services = len(all_services)
            hotels = len([s for s in all_services if s.type == 'hotel'])
            coaching = len([s for s in all_services if s.type == 'coaching'])
            doctors = len([s for s in all_services if s.type == 'doctor'])
            pg = len([s for s in all_services if s.type == 'pg'])
            libraries = len([s for s in all_services if s.type == 'library'])
        else:
            # Use dummy data counts
            total_services = len(SAMPLE_SERVICES)
            hotels = len([s for s in SAMPLE_SERVICES if s['type'] == 'hotel'])
            coaching = len([s for s in SAMPLE_SERVICES if s['type'] == 'coaching'])
            doctors = len([s for s in SAMPLE_SERVICES if s['type'] == 'doctor'])
            pg = len([s for s in SAMPLE_SERVICES if s['type'] == 'pg'])
            libraries = len([s for s in SAMPLE_SERVICES if s['type'] == 'library'])
        
        return {
            "total_services": total_services,
            "total_bookings": 150,
            "active_users": 1250,
            "total_revenue": 2500000.0,
            "hotels": hotels,
            "coaching": coaching,
            "doctors": doctors,
            "pg": pg,
            "libraries": libraries
        }
    except Exception as e:
        print(f"Error in stats: {e}")
        # Return dummy stats
        return {
            "total_services": 8,
            "total_bookings": 150,
            "active_users": 1250,
            "total_revenue": 2500000.0,
            "hotels": 2,
            "coaching": 2,
            "doctors": 2,
            "pg": 1,
            "libraries": 1
        }


@router.get("/featured")
async def get_featured_services(
    limit: int = 10,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get featured services for home page."""
    try:
        service_service = ServiceService(db)
        services = await service_service.get_featured_services(limit=limit)
        
        if services:
            return {"success": True, "data": services}
    except Exception as e:
        print(f"Error in featured: {e}")
    
    # Return dummy featured services
    featured = [s for s in SAMPLE_SERVICES if s.get('is_featured', False)]
    return {"success": True, "data": featured[:limit]}


@router.get("/trending")
async def get_trending_services(
    service_type: str = None,
    limit: int = 10,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get trending services by type."""
    try:
        service_service = ServiceService(db)
        services = await service_service.get_trending_services(
            limit=limit,
            service_type=service_type,
        )
        
        if services:
            return {"success": True, "data": services[:limit]}
    except Exception as e:
        print(f"Error in trending: {e}")
    
    # Return dummy trending services
    trending = SAMPLE_SERVICES.copy()
    if service_type:
        trending = [s for s in trending if s['type'] == service_type]
    return {"success": True, "data": trending[:limit]}


@router.get("/categories")
async def get_categories():
    """Get all service categories."""
    return {"success": True, "data": dev_store.get_categories()}


@router.get("/offers")
async def get_offers():
    """Get active offers for home page."""
    return {"success": True, "data": dev_store.get_offers()}


@router.get("/panel")
async def get_management_panel(
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Get owner/admin management panel data."""
    user_id = _value(current_user, "id")
    role = (_value(current_user, "role", "user") or "user").lower()

    if role not in {"owner", "admin"}:
        raise HTTPException(status_code=403, detail="Admin panel access denied")

    if db is None:
        services = dev_store.get_services(filters=ServiceFilter(), skip=0, limit=500)
        if role != "admin":
            services = [
                service for service in services if service.get("owner_id") == user_id
            ]

        service_ids = {service["id"] for service in services}
        all_bookings = dev_store.list_all_bookings()
        bookings = (
            all_bookings
            if role == "admin"
            else [
                booking
                for booking in all_bookings
                if booking.get("service_id") in service_ids
            ]
        )
        unread_notifications = dev_store.get_notifications(
            user_id,
            skip=0,
            limit=20,
        )["unread_count"]

        return {
            "success": True,
            "data": _build_panel_response(
                role=role,
                services=services,
                bookings=bookings,
                unread_notifications=unread_notifications,
            ),
        }

    booking_service = BookingService(db)

    if role == "admin":
        services_result = await db.execute(
            select(Service).order_by(Service.created_at.desc()).limit(500)
        )
        services = services_result.scalars().all()
        bookings = await booking_service.get_all_bookings(skip=0, limit=500)
    else:
        services_result = await db.execute(
            select(Service)
            .where(Service.owner_id == user_id)
            .order_by(Service.created_at.desc())
            .limit(500)
        )
        services = services_result.scalars().all()
        bookings = await booking_service.get_owner_bookings(
            user_id,
            skip=0,
            limit=500,
        )

    unread_notifications_result = await db.execute(
        select(func.count(Notification.id)).where(
            Notification.user_id == user_id,
            Notification.is_read == False,
        )
    )
    unread_notifications = unread_notifications_result.scalar() or 0

    return {
        "success": True,
        "data": _build_panel_response(
            role=role,
            services=services,
            bookings=bookings,
            unread_notifications=unread_notifications,
        ),
    }
