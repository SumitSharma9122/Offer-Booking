from __future__ import annotations

import hashlib
import hmac
import uuid
from typing import Any

import httpx
from fastapi import HTTPException

from app.core.config import Settings, get_settings


class PaymentGatewayService:
    def __init__(
        self,
        settings: Settings | None = None,
        client_factory: Any = httpx.AsyncClient,
    ) -> None:
        self.settings = settings or get_settings()
        self._client_factory = client_factory

    @property
    def has_razorpay_credentials(self) -> bool:
        return bool(
            self.settings.razorpay_key_id and self.settings.razorpay_key_secret
        )

    def _amount_in_paise(self, amount: float) -> int:
        return max(100, int(round(amount * 100)))

    def _normalize_gateway(self, gateway: str | None) -> str:
        normalized = (gateway or "").strip().lower()
        if normalized in {"upi_collect", "card_checkout", "bank_redirect"}:
            return "razorpay"
        return normalized or "razorpay"

    def _ensure_live_gateway_ready(self, gateway: str) -> None:
        if gateway != "razorpay":
            return

        if self.has_razorpay_credentials:
            return

        if self.settings.is_production:
            raise HTTPException(
                status_code=503,
                detail="Razorpay gateway is not configured for production.",
            )

    async def create_payment_order(
        self,
        *,
        booking_id: str,
        amount: float,
        payment_method: str,
        gateway: str,
    ) -> dict[str, Any]:
        normalized_gateway = self._normalize_gateway(gateway)
        self._ensure_live_gateway_ready(normalized_gateway)

        amount_paise = self._amount_in_paise(amount)
        if normalized_gateway != "razorpay" or not self.has_razorpay_credentials:
            return {
                "provider": "mock",
                "gateway": "mock",
                "order_id": f"mock_order_{uuid.uuid4().hex[:18]}",
                "amount": amount,
                "amount_paise": amount_paise,
                "currency": "INR",
                "key_id": "mock_key_id",
                "booking_id": booking_id,
                "payment_method": payment_method,
                "merchant_name": "Offer Booking",
                "description": f"Booking payment for {booking_id}",
            }

        payload = {
            "amount": amount_paise,
            "currency": "INR",
            "receipt": f"booking_{booking_id[:20]}",
            "notes": {
                "booking_id": booking_id,
                "payment_method": payment_method,
            },
        }

        auth = (
            self.settings.razorpay_key_id or "",
            self.settings.razorpay_key_secret or "",
        )
        async with self._client_factory(timeout=15, auth=auth) as client:
            response = await client.post(
                "https://api.razorpay.com/v1/orders",
                json=payload,
            )

        if response.status_code >= 400:
            detail = "Unable to create Razorpay order."
            try:
                response_data = response.json()
                detail = (
                    response_data.get("error", {}).get("description")
                    or response_data.get("description")
                    or detail
                )
            except Exception:
                pass
            raise HTTPException(status_code=502, detail=detail)

        order_data = response.json()
        return {
            "provider": "razorpay",
            "gateway": "razorpay",
            "order_id": order_data["id"],
            "amount": amount,
            "amount_paise": order_data.get("amount", amount_paise),
            "currency": order_data.get("currency", "INR"),
            "key_id": self.settings.razorpay_key_id,
            "booking_id": booking_id,
            "payment_method": payment_method,
            "merchant_name": "Offer Booking",
            "description": f"Booking payment for {booking_id}",
        }

    def verify_payment_signature(
        self,
        *,
        order_id: str,
        payment_id: str,
        signature: str,
        gateway: str,
    ) -> bool:
        normalized_gateway = self._normalize_gateway(gateway)

        if normalized_gateway == "mock" and not self.settings.is_production:
            return True

        if normalized_gateway != "razorpay" or not self.has_razorpay_credentials:
            return False

        payload = f"{order_id}|{payment_id}".encode("utf-8")
        expected_signature = hmac.new(
            (self.settings.razorpay_key_secret or "").encode("utf-8"),
            payload,
            hashlib.sha256,
        ).hexdigest()
        return hmac.compare_digest(expected_signature, signature)

    def verify_webhook_signature(
        self,
        *,
        raw_body: bytes,
        signature: str | None,
    ) -> bool:
        if not signature:
            return not self.settings.is_production

        webhook_secret = self.settings.razorpay_webhook_secret or ""
        if not webhook_secret:
            return not self.settings.is_production

        expected_signature = hmac.new(
            webhook_secret.encode("utf-8"),
            raw_body,
            hashlib.sha256,
        ).hexdigest()
        return hmac.compare_digest(expected_signature, signature)
