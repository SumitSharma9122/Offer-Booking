from fastapi import APIRouter, Depends, Header, HTTPException, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List, Optional
from datetime import datetime

from app.core import dev_store
from app.core.database import get_db_session
from app.models.service import Service
from app.schemas.booking import (
    BookingCreate,
    BookingResponse,
    BookingUpdate,
    PaymentCreate,
    PaymentOrderResponse,
    PaymentVerificationCreate,
)
from app.services.booking_service import BookingService
from app.api.v1.auth import get_current_user

router = APIRouter()


async def get_db_session_optional():
    """Optional database session that returns None if not available."""
    try:
        async for session in get_db_session():
            yield session
    except Exception:
        yield None


@router.get("/", response_model=List[BookingResponse])
async def list_bookings(
    status: Optional[str] = Query(None),
    booking_type: Optional[str] = Query(None),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """List bookings for the authenticated user."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    bookings = await booking_service.get_user_bookings(user_id, status, skip, limit)
    return bookings


@router.get("/my-bookings", response_model=List[BookingResponse])
async def get_my_bookings(
    status: Optional[str] = Query(None),
    booking_type: Optional[str] = Query(None),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get bookings for the authenticated user."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    bookings = await booking_service.get_user_bookings(user_id, status, skip, limit)
    return bookings


@router.post("/payments/webhook/razorpay")
async def handle_razorpay_webhook(
    request: Request,
    x_razorpay_signature: Optional[str] = Header(
        default=None,
        alias="X-Razorpay-Signature",
    ),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Process Razorpay payment webhooks using the raw request body."""
    booking_service = BookingService(db)
    raw_payload = await request.body()
    return await booking_service.handle_payment_webhook(
        raw_payload,
        x_razorpay_signature,
    )


@router.get("/{booking_id}", response_model=BookingResponse)
async def get_booking(
    booking_id: str,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get booking by ID."""
    booking_service = BookingService(db)
    booking = await booking_service.get_booking_by_id(booking_id)
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    booking_user_id = booking["user_id"] if isinstance(booking, dict) else booking.user_id
    if booking_user_id != user_id:
        raise HTTPException(status_code=403, detail="Booking access denied")
    return booking


@router.post("/")
async def create_booking(
    booking_data: BookingCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Create new booking."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    booking = await booking_service.create_booking(booking_data.model_dump(), user_id)
    return {"success": True, "data": booking}


@router.put("/{booking_id}")
async def update_booking(
    booking_id: str,
    booking_data: BookingUpdate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Update booking."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    existing_booking = await booking_service.get_booking_by_id(booking_id)
    if not existing_booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    existing_user_id = (
        existing_booking["user_id"]
        if isinstance(existing_booking, dict)
        else existing_booking.user_id
    )
    if existing_user_id != user_id:
        raise HTTPException(status_code=403, detail="Booking update denied")

    booking = await booking_service.update_booking(
        booking_id,
        booking_data.model_dump(exclude_unset=True),
    )
    return {"success": True, "data": booking}


@router.post("/{booking_id}/cancel")
async def cancel_booking(
    booking_id: str,
    reason: str = Query(...),
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Cancel booking."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    existing_booking = await booking_service.get_booking_by_id(booking_id)
    if not existing_booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    existing_user_id = (
        existing_booking["user_id"]
        if isinstance(existing_booking, dict)
        else existing_booking.user_id
    )
    if existing_user_id != user_id:
        raise HTTPException(status_code=403, detail="Booking cancellation denied")

    booking = await booking_service.cancel_booking(booking_id, reason)
    return {"success": True, "data": booking}


@router.post("/{booking_id}/payment/order", response_model=PaymentOrderResponse)
async def create_payment_order(
    booking_id: str,
    payment_data: PaymentCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Create a payment order for checkout."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    return await booking_service.create_payment_order(
        booking_id,
        payment_data.model_dump(),
        user_id,
    )


@router.post("/{booking_id}/payment")
async def process_payment(
    booking_id: str,
    payment_data: PaymentCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Process payment for booking."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    payment = await booking_service.process_payment(
        booking_id,
        payment_data.model_dump(),
        user_id,
    )
    return {"success": True, "data": payment}


@router.post("/{booking_id}/payment/verify")
async def verify_payment(
    booking_id: str,
    payment_data: PaymentVerificationCreate,
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Verify payment signature and mark booking as paid."""
    booking_service = BookingService(db)
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    payment = await booking_service.verify_payment(
        booking_id,
        payment_data.model_dump(),
        user_id,
    )
    return {"success": True, "data": payment}


@router.get("/available-slots/{service_id}")
async def get_available_slots(
    service_id: str,
    date: datetime = Query(...),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get available time slots."""
    booking_service = BookingService(db)
    slots = await booking_service.get_available_slots(service_id, date)
    return {"success": True, "data": slots}


@router.post("/verify-availability")
async def verify_availability(
    service_id: str = Query(...),
    start_date: datetime = Query(...),
    end_date: Optional[datetime] = Query(None),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Verify if slot is available before booking."""
    booking_service = BookingService(db)
    available = await booking_service.check_availability(service_id, start_date, end_date)
    return {"success": True, "available": available}


@router.post("/{booking_id}/owner-review")
async def owner_review_booking(
    booking_id: str,
    status: str = Query(...),
    current_user=Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Allow owner/admin to confirm, cancel, or complete incoming booking requests."""
    normalized_status = (status or '').strip().lower()
    if normalized_status not in {'confirmed', 'cancelled', 'completed'}:
        raise HTTPException(status_code=400, detail="Invalid owner review status")

    role = (current_user["role"] if isinstance(current_user, dict) else current_user.role or "user").lower()
    actor_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    if role not in {"owner", "admin"}:
        raise HTTPException(status_code=403, detail="Owner review access denied")

    booking_service = BookingService(db)
    booking = await booking_service.get_booking_by_id(booking_id)
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    service_id = booking["service_id"] if isinstance(booking, dict) else booking.service_id
    if db is None:
        updated = dev_store.owner_update_booking_status(
            booking_id,
            status=normalized_status,
            actor_id=actor_id,
        )
        if updated is None:
            raise HTTPException(status_code=403, detail="Booking review denied")
        return {"success": True, "data": updated}

    service_result = await db.execute(select(Service).where(Service.id == service_id))
    service = service_result.scalar_one_or_none()
    if service is None:
        raise HTTPException(status_code=404, detail="Service not found")
    if role != "admin" and service.owner_id != actor_id:
        raise HTTPException(status_code=403, detail="Booking review denied")

    updated = await booking_service.update_booking(
        booking_id,
        {"status": normalized_status},
    )
    return {"success": True, "data": updated}
