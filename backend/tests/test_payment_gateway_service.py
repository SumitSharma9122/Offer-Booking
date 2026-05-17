import asyncio
import hashlib
import hmac

import pytest
from fastapi import HTTPException

from app.core.config import Settings
from app.services.payment_gateway_service import PaymentGatewayService


class _FakeResponse:
    def __init__(self, status_code: int, payload: dict):
        self.status_code = status_code
        self._payload = payload

    def json(self):
        return self._payload


class _FakeAsyncClient:
    last_request = None

    def __init__(self, *_, **kwargs):
        self.kwargs = kwargs

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc, tb):
        return None

    async def post(self, url: str, json: dict):
        _FakeAsyncClient.last_request = {
            "url": url,
            "json": json,
            "auth": self.kwargs.get("auth"),
        }
        return _FakeResponse(
            200,
            {
                "id": "order_live_123",
                "amount": json["amount"],
                "currency": json["currency"],
            },
        )


def _run(coro):
    return asyncio.run(coro)


def test_dev_order_creation_uses_mock_order_without_gateway_credentials():
    service = PaymentGatewayService(settings=Settings())

    order = _run(
        service.create_payment_order(
            booking_id="booking-1",
            amount=1250.0,
            payment_method="upi",
            gateway="razorpay",
        )
    )

    assert order["provider"] == "mock"
    assert order["gateway"] == "mock"
    assert order["amount_paise"] == 125000


def test_production_order_creation_requires_gateway_credentials():
    service = PaymentGatewayService(
        settings=Settings(
            app_env="production",
            secret_key="x" * 32,
            allowed_hosts=["api.offerbooking.app"],
        )
    )

    with pytest.raises(HTTPException) as error:
        _run(
            service.create_payment_order(
                booking_id="booking-1",
                amount=499.0,
                payment_method="upi",
                gateway="razorpay",
            )
        )

    assert error.value.status_code == 503


def test_live_order_creation_calls_razorpay_orders_api():
    service = PaymentGatewayService(
        settings=Settings(
            razorpay_key_id="rzp_test_key",
            razorpay_key_secret="secret",
        ),
        client_factory=_FakeAsyncClient,
    )

    order = _run(
        service.create_payment_order(
            booking_id="booking-1",
            amount=499.0,
            payment_method="upi",
            gateway="upi_collect",
        )
    )

    assert order["provider"] == "razorpay"
    assert order["order_id"] == "order_live_123"
    assert _FakeAsyncClient.last_request["url"] == "https://api.razorpay.com/v1/orders"
    assert _FakeAsyncClient.last_request["auth"] == ("rzp_test_key", "secret")


def test_signature_verification_matches_expected_razorpay_signature():
    order_id = "order_live_123"
    payment_id = "pay_live_456"
    signature = hmac.new(
        b"secret",
        f"{order_id}|{payment_id}".encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()

    service = PaymentGatewayService(
        settings=Settings(
            razorpay_key_id="rzp_test_key",
            razorpay_key_secret="secret",
        )
    )

    assert service.verify_payment_signature(
        order_id=order_id,
        payment_id=payment_id,
        signature=signature,
        gateway="razorpay",
    )


def test_webhook_signature_verification_uses_raw_payload_and_webhook_secret():
    raw_body = b'{"event":"payment.captured","payload":{"payment":{"entity":{"id":"pay_1","order_id":"order_1"}}}}'
    signature = hmac.new(
        b"webhook-secret",
        raw_body,
        hashlib.sha256,
    ).hexdigest()

    service = PaymentGatewayService(
        settings=Settings(
            razorpay_webhook_secret="webhook-secret",
        )
    )

    assert service.verify_webhook_signature(
        raw_body=raw_body,
        signature=signature,
    )
