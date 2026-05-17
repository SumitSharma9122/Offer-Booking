import asyncio

import pytest

from app.core import dev_store

from .api_test_utils import ApiTestClient, login_and_get_headers


@pytest.fixture(autouse=True)
def reset_dev_store() -> None:
    dev_store.reset_dev_store()


def _run(coro):
    return asyncio.run(coro)


def test_end_to_end_multi_account_booking_and_payment_flow():
    async def scenario():
        async with ApiTestClient() as client:
            accounts = [
                {
                    "name": "Flow Customer",
                    "email": "customer.flow@example.com",
                    "phone": "+91 9000000001",
                    "password": "Customer@123",
                    "role": "user",
                },
                {
                    "name": "Flow Hotel Owner",
                    "email": "hotel.owner@example.com",
                    "phone": "+91 9000000002",
                    "password": "Hotel@123",
                    "role": "owner",
                },
                {
                    "name": "Flow PG Owner",
                    "email": "pg.owner@example.com",
                    "phone": "+91 9000000003",
                    "password": "PgOwner@123",
                    "role": "owner",
                },
                {
                    "name": "Flow Library Owner",
                    "email": "library.owner@example.com",
                    "phone": "+91 9000000004",
                    "password": "Library@123",
                    "role": "owner",
                },
                {
                    "name": "Flow Coaching Owner",
                    "email": "coaching.owner@example.com",
                    "phone": "+91 9000000005",
                    "password": "Coaching@123",
                    "role": "owner",
                },
            ]

            for account in accounts:
                register_response = await client.post(
                    "/api/v1/auth/register",
                    json=account,
                )
                assert register_response.status_code in {200, 400}, register_response.text
                if register_response.status_code == 200:
                    assert register_response.json()["role"] == account["role"]
                else:
                    assert register_response.json()["message"] == "Email already registered"

            customer_headers = await login_and_get_headers(
                client,
                email="customer.flow@example.com",
                password="Customer@123",
            )
            hotel_owner_headers = await login_and_get_headers(
                client,
                email="hotel.owner@example.com",
                password="Hotel@123",
            )
            pg_owner_headers = await login_and_get_headers(
                client,
                email="pg.owner@example.com",
                password="PgOwner@123",
            )
            library_owner_headers = await login_and_get_headers(
                client,
                email="library.owner@example.com",
                password="Library@123",
            )
            coaching_owner_headers = await login_and_get_headers(
                client,
                email="coaching.owner@example.com",
                password="Coaching@123",
            )

            profile_update = await client.put(
                "/api/v1/users/me",
                headers=customer_headers,
                json={
                    "name": "Flow Customer Updated",
                    "phone": "+91 9000000101",
                    "city": "Jaipur",
                    "bio": "End-to-end booking verifier",
                },
            )
            assert profile_update.status_code == 200, profile_update.text
            assert profile_update.json()["name"] == "Flow Customer Updated"

            settings_get = await client.get(
                "/api/v1/notifications/settings",
                headers=customer_headers,
            )
            assert settings_get.status_code == 200, settings_get.text

            settings_update = await client.put(
                "/api/v1/notifications/settings",
                headers=customer_headers,
                json={
                    "email_notifications": True,
                    "push_notifications": True,
                    "booking_updates": True,
                    "offers_and_deals": False,
                    "marketing_emails": False,
                },
            )
            assert settings_update.status_code == 200, settings_update.text
            assert settings_update.json()["data"]["offers_and_deals"] is False

            service_payloads = [
                (
                    "hotel",
                    hotel_owner_headers,
                    {
                        "name": "Flow Hotel Residency",
                        "type": "hotel",
                        "description": "Premium stay flow for API verification",
                        "latitude": 26.9124,
                        "longitude": 75.7873,
                        "address": "MI Road",
                        "city": "Jaipur",
                        "state": "Rajasthan",
                        "country": "India",
                        "pincode": "302001",
                        "phone": "+91 8000000001",
                        "email": "hotel@example.com",
                        "website": "https://hotel.example.com",
                        "price_range": "Rs 2400 - 3600",
                        "photos": ["https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1200"],
                        "extra_data": {
                            "amenities": ["WiFi", "Parking"],
                            "rooms": [
                                {
                                    "id": "room-flow-hotel-1",
                                    "room_type": "Deluxe",
                                    "price_per_night": 2600,
                                    "available_count": 4,
                                    "max_guests": 2,
                                }
                            ],
                        },
                    },
                ),
                (
                    "pg",
                    pg_owner_headers,
                    {
                        "name": "Flow PG House",
                        "type": "pg",
                        "description": "PG flow verification listing",
                        "latitude": 26.9140,
                        "longitude": 75.7900,
                        "address": "Bapu Nagar",
                        "city": "Jaipur",
                        "state": "Rajasthan",
                        "country": "India",
                        "pincode": "302015",
                        "phone": "+91 8000000002",
                        "email": "pg@example.com",
                        "website": "https://pg.example.com",
                        "price_range": "Rs 8500 / month",
                        "photos": ["https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=1200"],
                        "extra_data": {
                            "amenities": ["Food", "WiFi"],
                            "available_rooms": 8,
                        },
                    },
                ),
                (
                    "library",
                    library_owner_headers,
                    {
                        "name": "Flow Library Hub",
                        "type": "library",
                        "description": "Quiet reading and seat-booking verification flow",
                        "latitude": 26.9150,
                        "longitude": 75.7920,
                        "address": "Tonk Road",
                        "city": "Jaipur",
                        "state": "Rajasthan",
                        "country": "India",
                        "pincode": "302018",
                        "phone": "+91 8000000003",
                        "email": "library@example.com",
                        "website": "https://library.example.com",
                        "price_range": "Rs 1500 / month",
                        "photos": ["https://images.unsplash.com/photo-1521587760476-6c12a4b040da?w=1200"],
                        "extra_data": {
                            "seating_capacity": 120,
                            "timings": "06:00 AM - 11:00 PM",
                        },
                    },
                ),
                (
                    "coaching",
                    coaching_owner_headers,
                    {
                        "name": "Flow Coaching Institute",
                        "type": "coaching",
                        "description": "Coaching admission and test-series verification flow",
                        "latitude": 26.9170,
                        "longitude": 75.7960,
                        "address": "Malviya Nagar",
                        "city": "Jaipur",
                        "state": "Rajasthan",
                        "country": "India",
                        "pincode": "302017",
                        "phone": "+91 8000000004",
                        "email": "coaching@example.com",
                        "website": "https://coaching.example.com",
                        "price_range": "Rs 12000 / course",
                        "photos": ["https://images.unsplash.com/photo-1523050854058-8df90110c9f1?w=1200"],
                        "extra_data": {
                            "courses_offered": ["NEET", "JEE"],
                            "timings": "07:00 AM - 08:00 PM",
                            "test_series": [
                                {
                                    "id": "ts-flow-1",
                                    "title": "Target Rank Series",
                                    "price": 999,
                                    "total_tests": 12,
                                    "enrolled_count": 48,
                                    "is_free": False,
                                }
                            ],
                        },
                    },
                ),
            ]

            created_services = {}
            for service_type, headers, payload in service_payloads:
                response = await client.post(
                    "/api/v1/services/",
                    headers=headers,
                    json=payload,
                )
                assert response.status_code == 200, response.text
                created_services[service_type] = response.json()

            for service_type, service in created_services.items():
                list_response = await client.get(
                    "/api/v1/services/",
                    params={"service_type": service_type},
                )
                assert list_response.status_code == 200, list_response.text
                assert any(item["id"] == service["id"] for item in list_response.json())

            booking_targets = [
                ("hotel", created_services["hotel"]),
                ("pg", created_services["pg"]),
                ("library", created_services["library"]),
                ("coaching", created_services["coaching"]),
            ]

            created_booking_ids = []
            for booking_type, service in booking_targets:
                booking_response = await client.post(
                    "/api/v1/bookings/",
                    headers=customer_headers,
                    json={
                        "service_id": service["id"],
                        "booking_type": booking_type,
                        "item_name": service["name"],
                        "start_date": "2026-04-20T10:00:00",
                        "end_date": "2026-04-21T10:00:00",
                        "guest_details": {"guests": 1},
                        "special_requests": f"Flow booking for {booking_type}",
                    },
                )
                assert booking_response.status_code == 200, booking_response.text
                booking_payload = booking_response.json()
                assert booking_payload["success"] is True

                booking_data = booking_payload["data"]
                created_booking_ids.append(booking_data["id"])

                payment_order_response = await client.post(
                    f"/api/v1/bookings/{booking_data['id']}/payment/order",
                    headers=customer_headers,
                    json={
                        "payment_method": "upi",
                        "gateway": "upi_collect",
                        "amount": booking_data["total_amount"],
                    },
                )
                assert (
                    payment_order_response.status_code == 200
                ), payment_order_response.text
                payment_order = payment_order_response.json()

                payment_verify_response = await client.post(
                    f"/api/v1/bookings/{booking_data['id']}/payment/verify",
                    headers=customer_headers,
                    json={
                        "payment_method": "upi",
                        "gateway": payment_order["gateway"],
                        "amount": booking_data["total_amount"],
                        "order_id": payment_order["order_id"],
                        "payment_id": f"mock_payment_{booking_data['id']}",
                        "signature": "mock_signature",
                    },
                )
                assert (
                    payment_verify_response.status_code == 200
                ), payment_verify_response.text
                assert payment_verify_response.json()["success"] is True

            my_bookings = await client.get(
                "/api/v1/bookings/my-bookings",
                headers=customer_headers,
            )
            assert my_bookings.status_code == 200, my_bookings.text
            bookings_payload = my_bookings.json()
            assert len(bookings_payload) >= 4
            assert all(
                booking["id"] in created_booking_ids
                or booking["user_id"] == dev_store.DEMO_USER_ID
                for booking in bookings_payload
            )

            notifications_response = await client.get(
                "/api/v1/notifications/list",
                headers=customer_headers,
            )
            assert notifications_response.status_code == 200, notifications_response.text
            notification_items = notifications_response.json()["data"]["items"]
            assert any(
                item["notification_type"] == "booking" for item in notification_items
            )

            owner_notifications = await client.get(
                "/api/v1/notifications/list",
                headers=hotel_owner_headers,
            )
            assert owner_notifications.status_code == 200, owner_notifications.text
            assert any(
                item["title"] == "Listing published"
                for item in owner_notifications.json()["data"]["items"]
            )

            categories_response = await client.get("/api/v1/dashboard/categories")
            offers_response = await client.get("/api/v1/dashboard/offers")
            trending_response = await client.get(
                "/api/v1/dashboard/trending",
                params={"service_type": "hotel", "limit": 5},
            )

            assert categories_response.status_code == 200, categories_response.text
            assert offers_response.status_code == 200, offers_response.text
            assert trending_response.status_code == 200, trending_response.text

    _run(scenario())
