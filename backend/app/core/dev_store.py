from __future__ import annotations

import math
import re
import uuid
from copy import deepcopy
from datetime import datetime, timedelta, timezone
from typing import Any, Optional

from app.core.security import get_password_hash, verify_password
from app.schemas.service import ServiceCreate, ServiceFilter, ServiceUpdate
from app.schemas.user import UserCreate, UserUpdate
from app.utils.seed_data import SAMPLE_CATEGORIES, SAMPLE_OFFERS, SAMPLE_SERVICES

DEMO_USER_ID = "00000000-0000-0000-0000-000000000001"
DEMO_OWNER_ID = "00000000-0000-0000-0000-000000000002"


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _clone(value: Any) -> Any:
    return deepcopy(value)


def _extract_base_price(price_range: Optional[str]) -> float:
    if not price_range:
        return 500.0

    match = re.search(r"(\d+(?:\.\d+)?)", price_range.replace(",", ""))
    if match is None:
        return 500.0

    return float(match.group(1))


def _calculate_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    radius_km = 6371
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)

    a = (
        math.sin(dlat / 2) * math.sin(dlat / 2)
        + math.cos(math.radians(lat1))
        * math.cos(math.radians(lat2))
        * math.sin(dlon / 2)
        * math.sin(dlon / 2)
    )
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return radius_km * c


def _normalize_user(raw: dict[str, Any]) -> dict[str, Any]:
    now = _utcnow()
    user = _clone(raw)
    user.setdefault("id", str(uuid.uuid4()))
    user.setdefault("name", "User")
    user.setdefault("email", "")
    user.setdefault("phone", None)
    user.setdefault("provider", "local")
    user.setdefault("provider_id", None)
    user.setdefault("password_hash", get_password_hash("Demo@123"))
    user.setdefault("role", "user")
    user.setdefault("avatar_url", None)
    user.setdefault("is_active", True)
    user.setdefault("is_verified", True)
    user.setdefault("email_verified_at", now if user["is_verified"] else None)
    user.setdefault("phone_verified_at", None)
    user.setdefault("created_at", now)
    user.setdefault("updated_at", now)
    user.setdefault("last_login_at", None)
    user.setdefault("country", "India")
    user.setdefault("address", None)
    user.setdefault("city", None)
    user.setdefault("state", None)
    user.setdefault("pincode", None)
    user.setdefault("bio", None)
    user.setdefault("gender", None)
    user.setdefault("date_of_birth", None)
    user.setdefault("fcm_token", None)
    return user


def _normalize_service(raw: dict[str, Any]) -> dict[str, Any]:
    now = _utcnow()
    service = _clone(raw)
    extra_data = _clone(service.get("extra_data") or {})
    service.setdefault("id", str(uuid.uuid4()))
    service.setdefault("type", "service")
    service.setdefault("name", "Service")
    service.setdefault("description", None)
    service.setdefault("latitude", 0.0)
    service.setdefault("longitude", 0.0)
    service.setdefault("address", "")
    service.setdefault("city", "")
    service.setdefault("state", None)
    service.setdefault("country", "India")
    service.setdefault("pincode", None)
    service.setdefault("phone", None)
    service.setdefault("email", None)
    service.setdefault("website", None)
    service.setdefault("owner_id", DEMO_OWNER_ID)
    service.setdefault("avg_rating", 0.0)
    service.setdefault("total_reviews", 0)
    service.setdefault("price_range", None)
    service.setdefault("status", "approved")
    service.setdefault("is_active", True)
    service.setdefault("is_featured", False)
    service.setdefault("created_at", now)
    service.setdefault("updated_at", service["created_at"])
    service["photos"] = _clone(service.get("photos") or extra_data.get("photos") or [])
    service["extra_data"] = extra_data
    return service


def _normalize_notification(raw: dict[str, Any]) -> dict[str, Any]:
    now = _utcnow()
    notification = _clone(raw)
    notification.setdefault("id", str(uuid.uuid4()))
    notification.setdefault("user_id", DEMO_USER_ID)
    notification.setdefault("title", "Notification")
    notification.setdefault("body", "")
    notification.setdefault("notification_type", "general")
    notification.setdefault("data", {})
    notification.setdefault("is_read", False)
    notification.setdefault("read_at", None)
    notification.setdefault("created_at", now)
    notification.setdefault("updated_at", notification["created_at"])
    return notification


def _normalize_booking(raw: dict[str, Any]) -> dict[str, Any]:
    now = _utcnow()
    booking = _clone(raw)
    booking.setdefault("id", str(uuid.uuid4()))
    booking.setdefault("booking_number", f"BK{now.strftime('%y%m%d%H%M%S')}{uuid.uuid4().hex[:4].upper()}")
    booking.setdefault("user_id", DEMO_USER_ID)
    booking.setdefault("service_id", None)
    booking.setdefault("booking_type", "service")
    booking.setdefault("item_id", booking.get("service_id"))
    booking.setdefault("item_name", "Service")
    booking.setdefault("start_date", now + timedelta(days=1))
    booking.setdefault("end_date", booking["start_date"] + timedelta(hours=1))
    booking.setdefault("base_price", 500.0)
    booking.setdefault("tax_amount", 90.0)
    booking.setdefault("discount_amount", 0.0)
    booking.setdefault("total_amount", booking["base_price"] + booking["tax_amount"])
    booking.setdefault("status", "pending")
    booking.setdefault("payment_status", "pending")
    booking.setdefault("guest_details", {"guests": 1})
    booking.setdefault("special_requests", None)
    booking.setdefault("created_at", now)
    booking.setdefault("updated_at", booking["created_at"])
    booking.setdefault("cancelled_at", None)
    booking.setdefault("service_name", booking.get("item_name"))
    booking.setdefault("service_type", booking.get("booking_type"))
    booking.setdefault("user_name", None)
    return booking


def _seed_users() -> dict[str, dict[str, Any]]:
    now = _utcnow()
    users = [
        {
            "id": DEMO_USER_ID,
            "name": "Demo User",
            "email": "demo@offerbooking.app",
            "phone": "+91 9876543210",
            "password_hash": get_password_hash("Demo@123"),
            "role": "user",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=30),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": DEMO_OWNER_ID,
            "name": "Demo Owner",
            "email": "owner@offerbooking.app",
            "phone": "+91 9876543211",
            "password_hash": get_password_hash("Owner@123"),
            "role": "owner",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=60),
            "updated_at": now - timedelta(days=2),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Demo Admin",
            "email": "admin@offerbooking.app",
            "phone": "+91 9876543212",
            "password_hash": get_password_hash("Admin@123"),
            "role": "admin",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=90),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Flow Customer",
            "email": "customer.flow@example.com",
            "phone": "+91 9000000001",
            "password_hash": get_password_hash("Customer@123"),
            "role": "user",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=12),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Flow Hotel Owner",
            "email": "hotel.owner@example.com",
            "phone": "+91 9000000002",
            "password_hash": get_password_hash("Hotel@123"),
            "role": "owner",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=10),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Flow PG Owner",
            "email": "pg.owner@example.com",
            "phone": "+91 9000000003",
            "password_hash": get_password_hash("PgOwner@123"),
            "role": "owner",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=9),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Flow Library Owner",
            "email": "library.owner@example.com",
            "phone": "+91 9000000004",
            "password_hash": get_password_hash("Library@123"),
            "role": "owner",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=8),
            "updated_at": now - timedelta(days=1),
        },
        {
            "id": str(uuid.uuid4()),
            "name": "Flow Coaching Owner",
            "email": "coaching.owner@example.com",
            "phone": "+91 9000000005",
            "password_hash": get_password_hash("Coaching@123"),
            "role": "owner",
            "avatar_url": None,
            "is_active": True,
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now - timedelta(days=7),
            "updated_at": now - timedelta(days=1),
        },
    ]
    return {user["id"]: _normalize_user(user) for user in users}


def _seed_services() -> dict[str, dict[str, Any]]:
    now = _utcnow()
    services: dict[str, dict[str, Any]] = {}
    for index, raw in enumerate(SAMPLE_SERVICES):
        service = _normalize_service(raw)
        service["owner_id"] = DEMO_OWNER_ID
        service["created_at"] = now - timedelta(days=index + 1)
        service["updated_at"] = service["created_at"]
        services[service["id"]] = service
    return services


def _seed_bookings() -> dict[str, dict[str, Any]]:
    return {}


def _seed_notifications() -> dict[str, dict[str, Any]]:
    now = _utcnow()
    notifications = [
        {
            "id": str(uuid.uuid4()),
            "user_id": DEMO_USER_ID,
            "title": "Welcome to Offer Booking",
            "body": "Bell icon se nearby listings, bookings aur updates milenge.",
            "notification_type": "general",
            "is_read": False,
            "created_at": now - timedelta(hours=2),
            "updated_at": now - timedelta(hours=2),
        },
        {
            "id": str(uuid.uuid4()),
            "user_id": DEMO_OWNER_ID,
            "title": "Owner dashboard ready",
            "body": "Naya post karte hi listing status notification yahan aayega.",
            "notification_type": "general",
            "is_read": False,
            "created_at": now - timedelta(hours=1),
            "updated_at": now - timedelta(hours=1),
        },
    ]
    return {
        item["id"]: _normalize_notification(item)
        for item in notifications
    }


_users = _seed_users()
_services = _seed_services()
_bookings = _seed_bookings()
_notifications = _seed_notifications()
_notification_settings: dict[str, dict[str, Any]] = {}


def reset_dev_store() -> None:
    global _users, _services, _bookings, _notifications, _notification_settings
    _users = _seed_users()
    _services = _seed_services()
    _bookings = _seed_bookings()
    _notifications = _seed_notifications()
    _notification_settings = {}


def get_categories() -> list[dict[str, Any]]:
    return _clone(SAMPLE_CATEGORIES)


def get_offers() -> list[dict[str, Any]]:
    return _clone(SAMPLE_OFFERS)


def get_user_by_id(user_id: str) -> Optional[dict[str, Any]]:
    user = _users.get(user_id)
    return None if user is None else _clone(user)


def get_user_by_email(email: str) -> Optional[dict[str, Any]]:
    normalized_email = email.strip().lower()
    for user in _users.values():
        if user["email"].strip().lower() == normalized_email:
            return _clone(user)
    return None


def list_users(skip: int = 0, limit: int = 20) -> list[dict[str, Any]]:
    users = sorted(
        _users.values(),
        key=lambda user: user["created_at"],
        reverse=True,
    )
    return _clone(users[skip : skip + limit])


def create_user(user_data: UserCreate) -> dict[str, Any]:
    now = _utcnow()
    user = _normalize_user(
        {
            "id": str(uuid.uuid4()),
            "name": user_data.name.strip(),
            "email": user_data.email.strip().lower(),
            "phone": user_data.phone,
            "provider": "local",
            "password_hash": get_password_hash(user_data.password.strip()),
            "role": user_data.role or "user",
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now,
            "updated_at": now,
        }
    )
    _users[user["id"]] = user
    return _clone(user)


def update_user(user_id: str, user_data: UserUpdate) -> Optional[dict[str, Any]]:
    existing = _users.get(user_id)
    if existing is None:
        return None

    for key, value in user_data.model_dump(exclude_unset=True).items():
        if value is not None:
            existing[key] = value
    existing["updated_at"] = _utcnow()
    return _clone(existing)


def delete_user(user_id: str) -> bool:
    return _users.pop(user_id, None) is not None


def authenticate_user(email: str, password: str) -> Optional[dict[str, Any]]:
    user = get_user_by_email(email)
    if user is None or not verify_password(password, user.get("password_hash", "")):
        return None
    return user


def update_last_login(user_id: str) -> None:
    if user_id in _users:
        _users[user_id]["last_login_at"] = _utcnow()
        _users[user_id]["updated_at"] = _utcnow()


def update_fcm_token(user_id: str, fcm_token: str) -> Optional[dict[str, Any]]:
    user = _users.get(user_id)
    if user is None:
        return None
    user["fcm_token"] = fcm_token
    user["updated_at"] = _utcnow()
    return _clone(user)


def get_notification_settings(user_id: str) -> dict[str, Any]:
    settings = _notification_settings.get(user_id)
    if settings is None:
        settings = {
            "email_notifications": True,
            "push_notifications": True,
            "booking_updates": True,
            "offers_and_deals": True,
            "marketing_emails": False,
        }
        _notification_settings[user_id] = settings
    return _clone(settings)


def update_notification_settings(
    user_id: str,
    settings_data: dict[str, Any],
) -> dict[str, Any]:
    current = get_notification_settings(user_id)
    current.update(
        {
            "email_notifications": settings_data.get(
                "email_notifications",
                current["email_notifications"],
            ),
            "push_notifications": settings_data.get(
                "push_notifications",
                current["push_notifications"],
            ),
            "booking_updates": settings_data.get(
                "booking_updates",
                current["booking_updates"],
            ),
            "offers_and_deals": settings_data.get(
                "offers_and_deals",
                current["offers_and_deals"],
            ),
            "marketing_emails": settings_data.get(
                "marketing_emails",
                current["marketing_emails"],
            ),
        }
    )
    _notification_settings[user_id] = current
    return _clone(current)


def get_notifications(
    user_id: str,
    skip: int = 0,
    limit: int = 20,
) -> dict[str, Any]:
    notifications = [
        notification
        for notification in _notifications.values()
        if notification["user_id"] == user_id
    ]
    notifications.sort(key=lambda item: item["created_at"], reverse=True)
    items = notifications[skip : skip + limit]
    return {
        "items": _clone(items),
        "unread_count": sum(
            1 for notification in notifications if not notification.get("is_read", False)
        ),
        "total": len(notifications),
    }


def create_notification(
    user_id: str,
    *,
    title: str,
    body: str,
    notification_type: str = "general",
    data: Optional[dict[str, Any]] = None,
) -> dict[str, Any]:
    now = _utcnow()
    notification = _normalize_notification(
        {
            "id": str(uuid.uuid4()),
            "user_id": user_id,
            "title": title,
            "body": body,
            "notification_type": notification_type,
            "data": data or {},
            "is_read": False,
            "created_at": now,
            "updated_at": now,
        }
    )
    _notifications[notification["id"]] = notification
    return _clone(notification)


def mark_notifications_read(user_id: str, notification_ids: list[str]) -> int:
    updated = 0
    now = _utcnow()
    for notification_id in notification_ids:
        notification = _notifications.get(notification_id)
        if notification is None or notification["user_id"] != user_id:
            continue
        if not notification.get("is_read", False):
            notification["is_read"] = True
            notification["read_at"] = now
            notification["updated_at"] = now
            updated += 1
    return updated


def mark_all_notifications_read(user_id: str) -> int:
    unread_ids = [
        notification["id"]
        for notification in _notifications.values()
        if notification["user_id"] == user_id and not notification.get("is_read", False)
    ]
    return mark_notifications_read(user_id, unread_ids)


def delete_notification(user_id: str, notification_id: str) -> bool:
    notification = _notifications.get(notification_id)
    if notification is None or notification["user_id"] != user_id:
        return False
    _notifications.pop(notification_id, None)
    return True


def upsert_google_user(
    *,
    email: str,
    name: str,
    provider_id: str,
    avatar_url: Optional[str] = None,
) -> dict[str, Any]:
    existing = get_user_by_email(email)
    now = _utcnow()
    if existing is not None:
        user = _users[existing["id"]]
        user["name"] = name or user["name"]
        user["provider"] = "google"
        user["provider_id"] = provider_id
        user["avatar_url"] = avatar_url or user.get("avatar_url")
        user["is_verified"] = True
        user["email_verified_at"] = user.get("email_verified_at") or now
        user["updated_at"] = now
        return _clone(user)

    user = _normalize_user(
        {
            "id": str(uuid.uuid4()),
            "name": name,
            "email": email.strip().lower(),
            "provider": "google",
            "provider_id": provider_id,
            "avatar_url": avatar_url,
            "password_hash": get_password_hash(uuid.uuid4().hex),
            "role": "user",
            "is_verified": True,
            "email_verified_at": now,
            "created_at": now,
            "updated_at": now,
        }
    )
    _users[user["id"]] = user
    return _clone(user)


def _matches_service_filters(service: dict[str, Any], filters: ServiceFilter) -> bool:
    if not service.get("is_active", True):
        return False
    if filters.service_type and service["type"] != filters.service_type:
        return False
    if filters.city and filters.city.lower() not in service["city"].lower():
        return False
    if filters.rating and float(service.get("avg_rating", 0)) < filters.rating:
        return False
    if filters.lat is not None and filters.lng is not None:
        distance = _calculate_distance(
            filters.lat,
            filters.lng,
            float(service["latitude"]),
            float(service["longitude"]),
        )
        if distance > (filters.radius or 10):
            return False
    return True


def get_services(
    filters: Optional[ServiceFilter] = None,
    skip: int = 0,
    limit: int = 20,
    sort_by: str = "created_at",
) -> list[dict[str, Any]]:
    active_filters = filters or ServiceFilter()
    services = [service for service in _services.values() if _matches_service_filters(service, active_filters)]
    reverse = sort_by != "name"
    services.sort(key=lambda item: item.get(sort_by) or item["created_at"], reverse=reverse)
    return _clone(services[skip : skip + limit])


def get_service_by_id(service_id: str) -> Optional[dict[str, Any]]:
    service = _services.get(service_id)
    return None if service is None else _clone(service)


def search_services(query: str) -> list[dict[str, Any]]:
    normalized = query.strip().lower()
    if not normalized:
        return []

    results = [
        service
        for service in _services.values()
        if normalized in service["name"].lower()
        or normalized in (service.get("description") or "").lower()
        or normalized in service["city"].lower()
    ]
    results.sort(key=lambda item: (item.get("avg_rating", 0), item.get("total_reviews", 0)), reverse=True)
    return _clone(results[:50])


def get_nearby_services(
    lat: float,
    lng: float,
    radius: float = 10,
    service_type: Optional[str] = None,
) -> list[dict[str, Any]]:
    filters = ServiceFilter(
        service_type=service_type,
        lat=lat,
        lng=lng,
        radius=radius,
    )
    return get_services(filters=filters, skip=0, limit=100)


def get_featured_services(limit: int = 10) -> list[dict[str, Any]]:
    featured = [service for service in _services.values() if service.get("is_featured", False)]
    featured.sort(key=lambda item: item.get("created_at"), reverse=True)
    return _clone(featured[:limit])


def get_trending_services(limit: int = 10, service_type: Optional[str] = None) -> list[dict[str, Any]]:
    services = [
        service
        for service in _services.values()
        if service.get("is_active", True) and (service_type is None or service["type"] == service_type)
    ]
    services.sort(
        key=lambda item: (
            float(item.get("avg_rating", 0)),
            int(item.get("total_reviews", 0)),
            item.get("created_at"),
        ),
        reverse=True,
    )
    return _clone(services[:limit])


def create_service(service_data: ServiceCreate, owner_id: str) -> dict[str, Any]:
    now = _utcnow()
    service = _normalize_service(
        {
            **service_data.model_dump(),
            "id": str(uuid.uuid4()),
            "owner_id": owner_id,
            "created_at": now,
            "updated_at": now,
            "avg_rating": 0.0,
            "total_reviews": 0,
            "is_active": True,
            "is_featured": False,
            "status": "pending",
        }
    )
    _services[service["id"]] = service
    create_notification(
        owner_id,
        title="Listing published",
        body=f'{service["name"]} post ho gaya. Image aur map listing me dikh raha hai.',
        notification_type="general",
        data={
            "service_id": service["id"],
            "service_type": service["type"],
            "image_url": (service.get("photos") or [None])[0],
        },
    )
    return _clone(service)


def approve_service(service_id: str) -> Optional[dict[str, Any]]:
    existing = _services.get(service_id)
    if existing is None:
        return None
    existing["status"] = "approved"
    existing["is_active"] = True
    existing["verified_at"] = _utcnow()
    existing["updated_at"] = _utcnow()
    return _clone(existing)


def reject_service(service_id: str) -> Optional[dict[str, Any]]:
    existing = _services.get(service_id)
    if existing is None:
        return None
    existing["status"] = "rejected"
    existing["is_active"] = False
    existing["updated_at"] = _utcnow()
    return _clone(existing)


def update_service(service_id: str, service_data: ServiceUpdate) -> Optional[dict[str, Any]]:
    existing = _services.get(service_id)
    if existing is None:
        return None

    for key, value in service_data.model_dump(exclude_unset=True).items():
        existing[key] = value
    existing["updated_at"] = _utcnow()
    return _clone(existing)


def delete_service(service_id: str) -> bool:
    existing = _services.get(service_id)
    if existing is None:
        return False
    existing["is_active"] = False
    existing["updated_at"] = _utcnow()
    return True


def add_review(service_id: str, user_id: str, rating: int, comment: str) -> Optional[dict[str, Any]]:
    service = _services.get(service_id)
    if service is None:
        return None

    total_reviews = int(service.get("total_reviews", 0)) + 1
    new_average = ((float(service.get("avg_rating", 0)) * (total_reviews - 1)) + rating) / total_reviews
    service["total_reviews"] = total_reviews
    service["avg_rating"] = round(new_average, 2)
    service["updated_at"] = _utcnow()
    user = _users.get(user_id)
    return {
        "id": str(uuid.uuid4()),
        "service_id": service_id,
        "user_id": user_id,
        "rating": rating,
        "comment": comment,
        "created_at": _utcnow(),
        "user_name": user["name"] if user else "User",
        "user_avatar": user.get("avatar_url") if user else None,
    }


def add_room(service_id: str, room_data: dict[str, Any]) -> Optional[dict[str, Any]]:
    service = _services.get(service_id)
    if service is None:
        return None

    extra_data = service.setdefault("extra_data", {})
    rooms = list(extra_data.get("rooms") or [])
    room = {
        "id": str(uuid.uuid4()),
        "hotel_id": service_id,
        "room_type": room_data["room_type"],
        "description": room_data.get("description"),
        "price_per_night": room_data["price_per_night"],
        "max_guests": room_data.get("max_guests", 2),
        "total_rooms": room_data.get("total_rooms", 1),
        "available_count": room_data.get("total_rooms", 1),
        "amenities": room_data.get("amenities", []),
        "photos": [],
    }
    rooms.append(room)
    extra_data["rooms"] = rooms
    service["updated_at"] = _utcnow()
    return _clone(room)


def list_user_bookings(
    user_id: str,
    status: Optional[str] = None,
    skip: int = 0,
    limit: int = 20,
) -> list[dict[str, Any]]:
    bookings = [
        booking
        for booking in _bookings.values()
        if booking["user_id"] == user_id and (status is None or booking["status"] == status)
    ]
    bookings.sort(key=lambda item: item["created_at"], reverse=True)
    return _clone(bookings[skip : skip + limit])


def list_all_bookings() -> list[dict[str, Any]]:
    bookings = list(_bookings.values())
    bookings.sort(key=lambda item: item["created_at"], reverse=True)
    return _clone(bookings)


def get_booking_by_id(booking_id: str) -> Optional[dict[str, Any]]:
    booking = _bookings.get(booking_id)
    return None if booking is None else _clone(booking)


def check_availability(
    service_id: str,
    start_date: datetime,
    end_date: Optional[datetime] = None,
    item_id: Optional[str] = None,
) -> bool:
    requested_target = item_id or service_id

    for booking in _bookings.values():
        existing_target = booking.get("item_id") or booking.get("service_id")
        if (
            existing_target != requested_target
            or booking["status"] not in {"pending", "confirmed"}
        ):
            continue

        existing_start = booking["start_date"]
        existing_end = booking.get("end_date") or existing_start
        requested_end = end_date or start_date

        if start_date <= existing_end and requested_end >= existing_start:
            return False
    return True


def create_booking(booking_data: dict[str, Any], user_id: str) -> dict[str, Any]:
    service = _services.get(booking_data.get("service_id"))
    base_price = _extract_base_price(service.get("price_range") if service else None)
    tax_amount = round(base_price * 0.18, 2)
    booking = _normalize_booking(
        {
            "id": str(uuid.uuid4()),
            "user_id": user_id,
            "service_id": booking_data.get("service_id"),
            "booking_type": booking_data.get("booking_type") or (service.get("type") if service else "service"),
            "item_id": booking_data.get("item_id") or booking_data.get("service_id"),
            "item_name": booking_data.get("item_name") or (service.get("name") if service else "Service"),
            "start_date": booking_data.get("start_date"),
            "end_date": booking_data.get("end_date"),
            "base_price": base_price,
            "tax_amount": tax_amount,
            "discount_amount": 0.0,
            "total_amount": round(base_price + tax_amount, 2),
            "status": "pending",
            "payment_status": "pending",
            "guest_details": booking_data.get("guest_details", {"guests": 1}),
            "special_requests": booking_data.get("special_requests"),
            "service_name": service.get("name") if service else "Service",
            "service_type": service.get("type") if service else booking_data.get("booking_type"),
            "user_name": _users.get(user_id, {}).get("name"),
        }
    )
    _bookings[booking["id"]] = booking
    create_notification(
        user_id,
        title="Booking created",
        body=f'{booking["item_name"]} ke liye booking create ho gayi. Payment ke baad confirm hogi.',
        notification_type="booking",
        data={
            "booking_id": booking["id"],
            "service_id": booking.get("service_id"),
        },
    )
    return _clone(booking)


def cancel_booking(booking_id: str, reason: str) -> Optional[dict[str, Any]]:
    booking = _bookings.get(booking_id)
    if booking is None:
        return None
    booking["status"] = "cancelled"
    booking["cancellation_reason"] = reason
    booking["cancelled_at"] = _utcnow()
    booking["updated_at"] = booking["cancelled_at"]
    return _clone(booking)


def owner_update_booking_status(
    booking_id: str,
    *,
    status: str,
    actor_id: str,
) -> Optional[dict[str, Any]]:
    booking = _bookings.get(booking_id)
    if booking is None:
        return None

    service = _services.get(booking.get("service_id"))
    if service is None:
        return None

    actor = _users.get(actor_id)
    actor_role = (actor or {}).get("role", "user")
    if actor_role != "admin" and service.get("owner_id") != actor_id:
        return None

    booking["status"] = status
    booking["updated_at"] = _utcnow()
    if status == "cancelled":
        booking["cancelled_at"] = booking["updated_at"]
        booking["cancellation_reason"] = "Cancelled by owner"

    create_notification(
        booking["user_id"],
        title="Booking status updated",
        body=f'{booking["item_name"]} request is now {status}.',
        notification_type="booking",
        data={
            "booking_id": booking["id"],
            "service_id": booking.get("service_id"),
            "status": status,
        },
    )
    return _clone(booking)


def process_payment(booking_id: str, payment_data: dict[str, Any]) -> Optional[dict[str, Any]]:
    booking = _bookings.get(booking_id)
    if booking is None:
        return None
    booking["payment_status"] = "paid"
    booking["status"] = "confirmed"
    booking["updated_at"] = _utcnow()
    create_notification(
        booking["user_id"],
        title="Booking confirmed",
        body=f'{booking["item_name"]} ke liye payment successful raha aur booking confirm ho gayi.',
        notification_type="booking",
        data={
            "booking_id": booking["id"],
            "service_id": booking.get("service_id"),
        },
    )
    return {
        "id": str(uuid.uuid4()),
        "booking_id": booking_id,
        "amount": payment_data.get("amount", booking["total_amount"]),
        "currency": "INR",
        "payment_method": payment_data.get("payment_method"),
        "gateway": payment_data.get("gateway"),
        "status": "paid",
        "created_at": _utcnow(),
        "paid_at": _utcnow(),
    }


def get_available_slots(service_id: str, date: datetime) -> list[dict[str, Any]]:
    slots = [
        {"time": "09:00", "available": True},
        {"time": "10:00", "available": True},
        {"time": "11:00", "available": True},
        {"time": "12:00", "available": False},
        {"time": "14:00", "available": True},
        {"time": "15:00", "available": True},
        {"time": "16:00", "available": True},
        {"time": "17:00", "available": True},
    ]
    return _clone(slots)
