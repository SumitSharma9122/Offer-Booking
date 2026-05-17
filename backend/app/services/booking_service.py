from datetime import datetime, timezone
import json
import re
from typing import List, Optional
import uuid

from fastapi import HTTPException
from sqlalchemy import and_, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import dev_store
from app.models.booking import Booking, Payment
from app.models.service import Service
from app.services.payment_gateway_service import PaymentGatewayService


class BookingService:
    def __init__(self, db: AsyncSession | None):
        self.db = db
        self._payment_gateway = PaymentGatewayService()

    def _generate_booking_number(self) -> str:
        """Generate unique booking number."""
        timestamp = datetime.now().strftime("%y%m%d%H%M%S")
        random_part = uuid.uuid4().hex[:4].upper()
        return f"BK{timestamp}{random_part}"

    def _extract_base_price(self, price_range: Optional[str]) -> float:
        """Extract the starting numeric value from a formatted price range."""
        if not price_range:
            return 5000.0

        cleaned = re.sub(r"[^0-9.\-]", "", price_range.replace(",", ""))
        first_segment = cleaned.split("-")[0].strip()

        if not first_segment:
            return 5000.0

        try:
            return float(first_segment)
        except ValueError:
            return 5000.0

    async def get_booking_by_id(self, booking_id: str) -> Optional[Booking]:
        if self.db is None:
            return dev_store.get_booking_by_id(booking_id)
        result = await self.db.execute(select(Booking).where(Booking.id == booking_id))
        return result.scalar_one_or_none()

    def _value(self, item, key: str):
        if isinstance(item, dict):
            return item.get(key)
        return getattr(item, key, None)

    def _ensure_booking_access(self, booking, user_id: str):
        if booking is None:
            raise HTTPException(status_code=404, detail="Booking not found")

        booking_user_id = self._value(booking, "user_id")
        if booking_user_id != user_id:
            raise HTTPException(
                status_code=403,
                detail="You do not have access to this booking",
            )

    async def _get_payment_by_booking_id(self, booking_id: str) -> Optional[Payment]:
        if self.db is None:
            return None

        result = await self.db.execute(
            select(Payment).where(Payment.booking_id == booking_id)
        )
        return result.scalar_one_or_none()

    async def _get_payment_by_order_id(self, order_id: str) -> Optional[Payment]:
        if self.db is None:
            return None

        result = await self.db.execute(
            select(Payment).where(Payment.gateway_transaction_id == order_id)
        )
        return result.scalar_one_or_none()

    async def _upsert_pending_payment(
        self,
        *,
        booking_id: str,
        amount: float,
        payment_method: str,
        gateway: str,
        order_id: str,
    ) -> None:
        if self.db is None:
            return

        payment = await self._get_payment_by_booking_id(booking_id)
        now = datetime.now(timezone.utc)

        if payment is None:
            payment = Payment(
                id=str(uuid.uuid4()),
                booking_id=booking_id,
                amount=amount,
                currency="INR",
                payment_method=payment_method,
                gateway=gateway,
                gateway_transaction_id=order_id,
                status="pending",
                created_at=now,
                updated_at=now,
            )
            self.db.add(payment)
        else:
            payment.amount = amount
            payment.payment_method = payment_method
            payment.gateway = gateway
            payment.gateway_transaction_id = order_id
            payment.status = "pending"
            payment.updated_at = now

        await self.db.commit()

    async def _mark_payment_paid(
        self,
        *,
        booking,
        payment: Optional[Payment],
        amount: float,
        payment_method: str,
        gateway: str,
        order_id: str,
        payment_id: str,
    ) -> Payment:
        if self.db is None:
            raise HTTPException(
                status_code=500,
                detail="Database-backed payment updates require an active session.",
            )

        now = datetime.now(timezone.utc)
        stored_payment = payment or await self._get_payment_by_booking_id(booking.id)

        if stored_payment is None:
            stored_payment = Payment(
                id=str(uuid.uuid4()),
                booking_id=booking.id,
                amount=amount,
                currency="INR",
                payment_method=payment_method,
                gateway=gateway,
                gateway_transaction_id=order_id,
                gateway_payment_id=payment_id,
                status="paid",
                paid_at=now,
                created_at=now,
                updated_at=now,
            )
            self.db.add(stored_payment)
        else:
            stored_payment.amount = amount
            stored_payment.payment_method = payment_method
            stored_payment.gateway = gateway
            stored_payment.gateway_transaction_id = order_id
            stored_payment.gateway_payment_id = payment_id
            stored_payment.status = "paid"
            stored_payment.paid_at = now
            stored_payment.updated_at = now

        booking.payment_status = "paid"
        booking.status = "confirmed"
        booking.updated_at = now

        await self.db.commit()
        await self.db.refresh(stored_payment)
        return stored_payment

    async def handle_payment_webhook(
        self,
        raw_payload: bytes,
        signature: str | None,
    ) -> dict:
        if not self._payment_gateway.verify_webhook_signature(
            raw_body=raw_payload,
            signature=signature,
        ):
            raise HTTPException(
                status_code=400,
                detail="Invalid Razorpay webhook signature",
            )

        try:
            payload = json.loads(raw_payload.decode("utf-8"))
        except json.JSONDecodeError as error:
            raise HTTPException(
                status_code=400,
                detail="Webhook payload is not valid JSON",
            ) from error

        event_name = (payload.get("event") or "").strip()
        payment_entity = (
            payload.get("payload", {})
            .get("payment", {})
            .get("entity", {})
        )
        order_id = payment_entity.get("order_id")
        payment_id = payment_entity.get("id")

        if not order_id:
            return {
                "success": True,
                "processed": False,
                "event": event_name,
                "message": "Webhook acknowledged without order mapping.",
            }

        if self.db is None:
            return {
                "success": True,
                "processed": False,
                "event": event_name,
                "message": "Webhook acknowledged in development mode.",
            }

        payment = await self._get_payment_by_order_id(order_id)
        if payment is None:
            return {
                "success": True,
                "processed": False,
                "event": event_name,
                "message": "Webhook acknowledged without matching booking payment.",
            }

        booking = await self.get_booking_by_id(payment.booking_id)
        if booking is None:
            return {
                "success": True,
                "processed": False,
                "event": event_name,
                "message": "Webhook acknowledged without matching booking.",
            }

        if event_name == "payment.failed":
            payment.status = "failed"
            payment.gateway_payment_id = payment_id or payment.gateway_payment_id
            payment.updated_at = datetime.now(timezone.utc)
            booking.payment_status = "failed"
            booking.updated_at = datetime.now(timezone.utc)
            await self.db.commit()
            return {
                "success": True,
                "processed": True,
                "event": event_name,
                "booking_id": booking.id,
            }

        if event_name != "payment.captured":
            return {
                "success": True,
                "processed": False,
                "event": event_name,
                "message": "Webhook event ignored.",
            }

        captured_amount = payment_entity.get("amount")
        resolved_amount = (
            float(captured_amount) / 100.0
            if captured_amount is not None
            else float(payment.amount or booking.total_amount or 0)
        )

        stored_payment = await self._mark_payment_paid(
            booking=booking,
            payment=payment,
            amount=resolved_amount,
            payment_method=(payment_entity.get("method") or payment.payment_method or "upi"),
            gateway=(payment.gateway or "razorpay"),
            order_id=order_id,
            payment_id=payment_id or payment.gateway_payment_id or "",
        )
        return {
            "success": True,
            "processed": True,
            "event": event_name,
            "booking_id": stored_payment.booking_id,
            "payment_id": stored_payment.gateway_payment_id,
        }

    async def create_payment_order(
        self,
        booking_id: str,
        payment_data: dict,
        user_id: str,
    ) -> dict:
        booking = await self.get_booking_by_id(booking_id)
        self._ensure_booking_access(booking, user_id)

        booking_payment_status = (self._value(booking, "payment_status") or "").lower()
        if booking_payment_status == "paid":
            raise HTTPException(
                status_code=409,
                detail="Booking payment is already completed",
            )

        amount = float(
            payment_data.get("amount")
            or self._value(booking, "total_amount")
            or 0
        )
        payment_method = payment_data.get("payment_method") or "upi"
        gateway = payment_data.get("gateway") or "razorpay"
        order = await self._payment_gateway.create_payment_order(
            booking_id=booking_id,
            amount=amount,
            payment_method=payment_method,
            gateway=gateway,
        )
        await self._upsert_pending_payment(
            booking_id=booking_id,
            amount=amount,
            payment_method=payment_method,
            gateway=order.get("gateway") or gateway,
            order_id=order["order_id"],
        )
        return order

    async def verify_payment(
        self,
        booking_id: str,
        payment_data: dict,
        user_id: str,
    ) -> Payment:
        booking = await self.get_booking_by_id(booking_id)
        self._ensure_booking_access(booking, user_id)

        order_id = payment_data.get("order_id")
        payment_id = payment_data.get("payment_id")
        signature = payment_data.get("signature")
        gateway = payment_data.get("gateway") or "razorpay"
        if not order_id or not payment_id or not signature:
            raise HTTPException(
                status_code=400,
                detail="Payment verification payload is incomplete",
            )

        is_verified = self._payment_gateway.verify_payment_signature(
            order_id=order_id,
            payment_id=payment_id,
            signature=signature,
            gateway=gateway,
        )
        if not is_verified:
            raise HTTPException(
                status_code=400,
                detail="Payment signature verification failed",
            )

        if self.db is None:
            return dev_store.process_payment(
                booking_id,
                {
                    "amount": payment_data.get("amount"),
                    "payment_method": payment_data.get("payment_method"),
                    "gateway": gateway,
                    "gateway_transaction_id": order_id,
                    "gateway_payment_id": payment_id,
                },
            )

        payment = await self._get_payment_by_order_id(order_id)
        if payment is not None and payment.booking_id != booking_id:
            raise HTTPException(
                status_code=409,
                detail="Payment order is already linked to another booking.",
            )

        if (
            payment is not None
            and payment.status == "paid"
            and payment.gateway_payment_id == payment_id
        ):
            return payment

        return await self._mark_payment_paid(
            booking=booking,
            payment=payment,
            amount=float(
                payment_data.get("amount")
                or self._value(booking, "total_amount")
                or 0
            ),
            payment_method=payment_data.get("payment_method") or "upi",
            gateway=gateway,
            order_id=order_id,
            payment_id=payment_id,
        )

    async def get_booking_by_number(self, booking_number: str) -> Optional[Booking]:
        if self.db is None:
            bookings = dev_store.list_all_bookings()
            for booking in bookings:
                if booking["booking_number"] == booking_number:
                    return booking
            return None
        result = await self.db.execute(
            select(Booking).where(Booking.booking_number == booking_number)
        )
        return result.scalar_one_or_none()

    async def get_user_bookings(
        self,
        user_id: str,
        status: Optional[str] = None,
        skip: int = 0,
        limit: int = 20,
    ) -> List[Booking]:
        if self.db is None:
            return dev_store.list_user_bookings(
                user_id,
                status=status,
                skip=skip,
                limit=limit,
            )

        query = select(Booking).where(Booking.user_id == user_id)

        if status:
            query = query.where(Booking.status == status)

        query = query.order_by(Booking.created_at.desc()).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return result.scalars().all()

    async def get_owner_bookings(
        self,
        owner_id: str,
        status: Optional[str] = None,
        skip: int = 0,
        limit: int = 20,
    ) -> List[Booking]:
        if self.db is None:
            owner_services = {
                service["id"]
                for service in dev_store.get_services(filters=None, skip=0, limit=500)
                if service["owner_id"] == owner_id
            }
            bookings = [
                booking
                for booking in dev_store.list_all_bookings()
                if booking["service_id"] in owner_services
                and (status is None or booking["status"] == status)
            ]
            return bookings[skip : skip + limit]

        query = select(Booking).join(Service).where(Service.owner_id == owner_id)

        if status:
            query = query.where(Booking.status == status)

        query = query.order_by(Booking.created_at.desc()).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return result.scalars().all()

    async def get_all_bookings(
        self,
        status: Optional[str] = None,
        booking_type: Optional[str] = None,
        start_date: Optional[datetime] = None,
        end_date: Optional[datetime] = None,
        skip: int = 0,
        limit: int = 20,
    ) -> List[Booking]:
        if self.db is None:
            bookings = dev_store.list_all_bookings()
            if status:
                bookings = [booking for booking in bookings if booking["status"] == status]
            if booking_type:
                bookings = [booking for booking in bookings if booking["booking_type"] == booking_type]
            if start_date:
                bookings = [booking for booking in bookings if booking["start_date"] >= start_date]
            if end_date:
                bookings = [booking for booking in bookings if (booking.get("end_date") or booking["start_date"]) <= end_date]
            bookings.sort(key=lambda item: item["created_at"], reverse=True)
            return bookings[skip : skip + limit]

        query = select(Booking)

        if status:
            query = query.where(Booking.status == status)
        if booking_type:
            query = query.where(Booking.booking_type == booking_type)
        if start_date:
            query = query.where(Booking.start_date >= start_date)
        if end_date:
            query = query.where(Booking.end_date <= end_date)

        query = query.order_by(Booking.created_at.desc()).offset(skip).limit(limit)
        result = await self.db.execute(query)
        return result.scalars().all()

    async def create_booking(self, booking_data: dict, user_id: str) -> Booking:
        requested_service_id = booking_data.get("service_id")
        requested_item_id = booking_data.get("item_id") or requested_service_id

        if self.db is None:
            is_available = dev_store.check_availability(
                requested_service_id,
                booking_data.get("start_date"),
                booking_data.get("end_date"),
                requested_item_id,
            )
            if not is_available:
                raise HTTPException(status_code=409, detail="Selected slot is no longer available")
            return dev_store.create_booking(booking_data, user_id)

        service = await self.db.execute(
            select(Service).where(Service.id == requested_service_id)
        )
        service = service.scalar_one_or_none()

        is_available = await self.check_availability(
            service.id if service else requested_service_id,
            booking_data.get("start_date"),
            booking_data.get("end_date"),
            requested_item_id,
        )
        if not is_available:
            raise HTTPException(status_code=409, detail="Selected slot is no longer available")

        base_price = self._extract_base_price(service.price_range if service else None)
        tax_amount = base_price * 0.18
        total_amount = base_price + tax_amount
        item_name = booking_data.get("item_name") or (service.name if service else "Service")

        booking = Booking(
            id=str(uuid.uuid4()),
            booking_number=self._generate_booking_number(),
            user_id=user_id,
            service_id=service.id if service else None,
            booking_type=booking_data.get("booking_type") or (service.type if service else "service"),
            item_id=requested_item_id,
            item_name=item_name,
            start_date=booking_data.get("start_date"),
            end_date=booking_data.get("end_date"),
            base_price=base_price,
            tax_amount=tax_amount,
            discount_amount=0.0,
            total_amount=total_amount,
            status="pending",
            payment_status="pending",
            guest_details=booking_data.get("guest_details", {}),
            special_requests=booking_data.get("special_requests"),
        )

        self.db.add(booking)
        await self.db.commit()
        await self.db.refresh(booking)
        return booking

    async def update_booking(
        self, booking_id: str, booking_data: dict
    ) -> Optional[Booking]:
        if self.db is None:
            booking = dev_store.get_booking_by_id(booking_id)
            if booking is None:
                return None
            if booking_data.get("status") == "cancelled":
                return dev_store.cancel_booking(
                    booking_id,
                    booking_data.get("special_requests") or "Cancelled",
                )
            return booking

        booking = await self.get_booking_by_id(booking_id)
        if not booking:
            return None

        for key, value in booking_data.items():
            if value is not None and hasattr(booking, key):
                setattr(booking, key, value)

        booking.updated_at = datetime.now(timezone.utc)
        await self.db.commit()
        await self.db.refresh(booking)
        return booking

    async def cancel_booking(self, booking_id: str, reason: str) -> Optional[Booking]:
        if self.db is None:
            return dev_store.cancel_booking(booking_id, reason)

        booking = await self.get_booking_by_id(booking_id)
        if not booking:
            return None

        booking.status = "cancelled"
        booking.cancellation_reason = reason
        booking.cancelled_at = datetime.now(timezone.utc)
        booking.updated_at = datetime.now(timezone.utc)

        await self.db.commit()
        await self.db.refresh(booking)
        return booking

    async def process_payment(
        self,
        booking_id: str,
        payment_data: dict,
        user_id: str,
    ) -> Payment:
        booking = await self.get_booking_by_id(booking_id)
        self._ensure_booking_access(booking, user_id)

        if self.db is None:
            return dev_store.process_payment(booking_id, payment_data)

        if (
            self._payment_gateway.settings.is_production
            or self._payment_gateway.has_razorpay_credentials
        ):
            raise HTTPException(
                status_code=400,
                detail="Use payment order creation and verification for live gateway payments.",
            )

        payment = Payment(
            id=str(uuid.uuid4()),
            booking_id=booking_id,
            amount=payment_data.get("amount"),
            currency="INR",
            payment_method=payment_data.get("payment_method"),
            gateway=payment_data.get("gateway"),
            status="pending",
        )

        self.db.add(payment)

        if booking:
            booking.payment_status = "paid"
            booking.status = "confirmed"

        await self.db.commit()
        await self.db.refresh(payment)
        return payment

    async def check_availability(
        self,
        service_id: str,
        start_date: datetime,
        end_date: Optional[datetime] = None,
        item_id: Optional[str] = None,
    ) -> bool:
        if self.db is None:
            return dev_store.check_availability(
                service_id,
                start_date,
                end_date,
                item_id,
            )

        requested_end = end_date or start_date

        filters = [
            Booking.status.in_(["pending", "confirmed"]),
            Booking.start_date <= requested_end,
            func.coalesce(Booking.end_date, Booking.start_date) >= start_date,
        ]

        if item_id:
            filters.append(Booking.item_id == item_id)
        elif service_id:
            filters.append(
                or_(
                    Booking.service_id == service_id,
                    Booking.item_id == service_id,
                )
            )
        else:
            return True

        query = select(Booking).where(
            and_(
                *filters,
            )
        )

        result = await self.db.execute(query)
        conflicting = result.scalars().all()

        return len(conflicting) == 0

    async def get_available_slots(self, service_id: str, date: datetime) -> List[dict]:
        if self.db is None:
            return dev_store.get_available_slots(service_id, date)
        return [
            {"time": "09:00", "available": True},
            {"time": "10:00", "available": True},
            {"time": "11:00", "available": True},
            {"time": "12:00", "available": False},
            {"time": "14:00", "available": True},
            {"time": "15:00", "available": True},
            {"time": "16:00", "available": True},
            {"time": "17:00", "available": True},
        ]
