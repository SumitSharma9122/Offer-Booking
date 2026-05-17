import asyncio

import pytest

from app.core import dev_store

from .api_test_utils import ApiTestClient, login_and_get_headers


@pytest.fixture(autouse=True)
def reset_dev_store() -> None:
    dev_store.reset_dev_store()


def _run(coro):
    return asyncio.run(coro)


def test_owner_dashboard_panel_shows_owned_services_and_bookings():
    async def scenario():
        async with ApiTestClient() as client:
            owner_account = {
                "name": "Panel Owner",
                "email": "panel.owner@example.com",
                "phone": "+91 9100000001",
                "password": "PanelOwner@123",
                "role": "owner",
            }
            customer_account = {
                "name": "Panel Customer",
                "email": "panel.customer@example.com",
                "phone": "+91 9100000002",
                "password": "PanelCustomer@123",
                "role": "user",
            }

            owner_register = await client.post(
                "/api/v1/auth/register",
                json=owner_account,
            )
            assert owner_register.status_code == 200, owner_register.text

            customer_register = await client.post(
                "/api/v1/auth/register",
                json=customer_account,
            )
            assert customer_register.status_code == 200, customer_register.text

            owner_headers = await login_and_get_headers(
                client,
                email=owner_account["email"],
                password=owner_account["password"],
            )
            customer_headers = await login_and_get_headers(
                client,
                email=customer_account["email"],
                password=customer_account["password"],
            )

            create_service = await client.post(
                "/api/v1/services/",
                headers=owner_headers,
                json={
                    "name": "Owner Panel Residency",
                    "type": "hotel",
                    "description": "Owner dashboard verification listing",
                    "latitude": 28.6139,
                    "longitude": 77.2090,
                    "address": "Connaught Place",
                    "city": "New Delhi",
                    "state": "Delhi",
                    "country": "India",
                    "pincode": "110001",
                    "phone": "+91 9100000011",
                    "email": "owner-panel@example.com",
                    "website": "https://owner-panel.example.com",
                    "price_range": "Rs 2200 - 3400",
                    "photos": [
                        "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1200"
                    ],
                    "extra_data": {
                        "amenities": ["WiFi", "Breakfast"],
                    },
                },
            )
            assert create_service.status_code == 200, create_service.text
            service_id = create_service.json()["id"]

            create_booking = await client.post(
                "/api/v1/bookings/",
                headers=customer_headers,
                json={
                    "service_id": service_id,
                    "booking_type": "hotel",
                    "item_name": "Owner Panel Residency",
                    "start_date": "2026-05-01T10:00:00",
                    "end_date": "2026-05-02T10:00:00",
                    "guest_details": {"guests": 2},
                    "special_requests": "Late check-in",
                },
            )
            assert create_booking.status_code == 200, create_booking.text
            booking_data = create_booking.json()["data"]

            payment_order = await client.post(
                f"/api/v1/bookings/{booking_data['id']}/payment/order",
                headers=customer_headers,
                json={
                    "payment_method": "upi",
                    "gateway": "upi_collect",
                    "amount": booking_data["total_amount"],
                },
            )
            assert payment_order.status_code == 200, payment_order.text
            order_data = payment_order.json()

            payment_verify = await client.post(
                f"/api/v1/bookings/{booking_data['id']}/payment/verify",
                headers=customer_headers,
                json={
                    "payment_method": "upi",
                    "gateway": order_data["gateway"],
                    "amount": booking_data["total_amount"],
                    "order_id": order_data["order_id"],
                    "payment_id": f"mock_payment_{booking_data['id']}",
                    "signature": "mock_signature",
                },
            )
            assert payment_verify.status_code == 200, payment_verify.text

            panel_response = await client.get(
                "/api/v1/dashboard/panel",
                headers=owner_headers,
            )
            assert panel_response.status_code == 200, panel_response.text

            panel_data = panel_response.json()["data"]
            assert panel_data["role"] == "owner"
            assert panel_data["summary"]["total_services"] == 1
            assert panel_data["summary"]["total_bookings"] == 1
            assert panel_data["summary"]["paid_bookings"] == 1
            assert panel_data["service_mix"]["hotel"] == 1
            assert panel_data["services"][0]["name"] == "Owner Panel Residency"
            assert panel_data["recent_bookings"][0]["item_name"] == "Owner Panel Residency"

    _run(scenario())


def test_regular_user_cannot_open_dashboard_panel():
    async def scenario():
        async with ApiTestClient() as client:
            account = {
                "name": "Regular User",
                "email": "regular.user@example.com",
                "phone": "+91 9100000003",
                "password": "RegularUser@123",
                "role": "user",
            }

            register_response = await client.post(
                "/api/v1/auth/register",
                json=account,
            )
            assert register_response.status_code == 200, register_response.text

            headers = await login_and_get_headers(
                client,
                email=account["email"],
                password=account["password"],
            )

            panel_response = await client.get(
                "/api/v1/dashboard/panel",
                headers=headers,
            )
            assert panel_response.status_code == 403, panel_response.text

    _run(scenario())


def test_admin_can_approve_and_reject_services():
    async def scenario():
        async with ApiTestClient() as client:
            owner_account = {
                "name": "Moderation Owner",
                "email": "moderation.owner@example.com",
                "phone": "+91 9100000041",
                "password": "ModerationOwner@123",
                "role": "owner",
            }

            owner_register = await client.post(
                "/api/v1/auth/register",
                json=owner_account,
            )
            assert owner_register.status_code == 200, owner_register.text

            admin_headers = await login_and_get_headers(
                client,
                email="admin@offerbooking.app",
                password="Admin@123",
            )
            owner_headers = await login_and_get_headers(
                client,
                email=owner_account["email"],
                password=owner_account["password"],
            )

            create_service = await client.post(
                "/api/v1/services/",
                headers=owner_headers,
                json={
                    "name": "Moderation Pending Service",
                    "type": "hotel",
                    "description": "Service waiting for admin moderation",
                    "latitude": 28.6139,
                    "longitude": 77.2090,
                    "address": "Karol Bagh",
                    "city": "New Delhi",
                    "state": "Delhi",
                    "country": "India",
                    "pincode": "110005",
                    "phone": "+91 9100000042",
                    "email": "moderation-service@example.com",
                    "website": "https://moderation-service.example.com",
                    "price_range": "Rs 1999 - 2499",
                    "photos": [],
                    "extra_data": {},
                },
            )
            assert create_service.status_code == 200, create_service.text
            service_payload = create_service.json()
            assert service_payload["status"] == "pending"

            approve_response = await client.post(
                f"/api/v1/services/{service_payload['id']}/approve",
                headers=admin_headers,
            )
            assert approve_response.status_code == 200, approve_response.text
            assert approve_response.json()["status"] == "approved"
            assert approve_response.json()["is_active"] is True

            reject_response = await client.post(
                f"/api/v1/services/{service_payload['id']}/reject",
                headers=admin_headers,
            )
            assert reject_response.status_code == 200, reject_response.text
            assert reject_response.json()["status"] == "rejected"
            assert reject_response.json()["is_active"] is False

    _run(scenario())
