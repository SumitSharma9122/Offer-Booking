from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Body, HTTPException

from .service import REAL_SAMPLE_SERVICES

router = APIRouter()


def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


BOOKINGS: list[dict] = [
    {
        "id": "booking_blue_orchid_1",
        "service_id": "svc_hotel_blue_orchid",
        "service_title": "Blue Orchid Residency",
        "user_id": "usr_customer_demo",
        "user_name": "Rahul Sharma",
        "user_phone": "9876543210",
        "booking_date": "2026-05-10T10:00:00Z",
        "check_in": "2026-05-24T12:00:00Z",
        "check_out": "2026-05-26T10:00:00Z",
        "amount": 7552.0,
        "status": "confirmed",
        "payment_status": "paid",
    }
]


def _find_service(service_id: str) -> dict | None:
    return next((service for service in REAL_SAMPLE_SERVICES if service["id"] == service_id), None)


@router.get("/")
def list_bookings():
    return {"data": BOOKINGS}


@router.post("/")
def create_booking(payload: dict = Body(...)):
    service_id = str(payload.get("service_id", "")).strip()
    service = _find_service(service_id)
    if service is None:
        raise HTTPException(status_code=404, detail="Service not found")

    booking = {
        "id": str(uuid.uuid4()),
        "service_id": service_id,
        "service_title": payload.get("service_title") or service["title"],
        "user_id": payload.get("user_id", "usr_customer_demo"),
        "user_name": payload.get("user_name", "Guest User"),
        "user_phone": payload.get("user_phone", ""),
        "booking_date": _utc_now_iso(),
        "check_in": payload.get("check_in") or _utc_now_iso(),
        "check_out": payload.get("check_out"),
        "amount": float(payload.get("amount", 0) or 0),
        "status": "confirmed",
        "payment_status": "paid",
    }
    BOOKINGS.insert(0, booking)
    return {"status": "success", "data": booking}


@router.delete("/{booking_id}")
def cancel_booking(booking_id: str):
    booking = next((item for item in BOOKINGS if item["id"] == booking_id), None)
    if booking is None:
        raise HTTPException(status_code=404, detail="Booking not found")

    booking["status"] = "cancelled"
    booking["payment_status"] = booking.get("payment_status", "paid")
    return {"status": "success", "data": booking}
