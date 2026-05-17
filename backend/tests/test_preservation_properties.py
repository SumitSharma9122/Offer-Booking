import asyncio

import pytest
from hypothesis import given, settings, strategies as st

from app.core import dev_store

from .api_test_utils import ApiTestClient, login_and_get_headers


@pytest.fixture(autouse=True)
def reset_dev_store() -> None:
    dev_store.reset_dev_store()


def _run(coro):
    return asyncio.run(coro)


class TestPreservationProperties:
    def test_bookings_list_endpoint_exists_for_authenticated_user(self):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.get("/api/v1/bookings/", headers=headers)

                assert response.status_code == 200, response.text
                assert isinstance(response.json(), list)

        _run(scenario())

    def test_auth_me_endpoint_still_requires_authentication(self):
        async def scenario():
            async with ApiTestClient() as client:
                response = await client.get("/api/v1/auth/me")

                assert response.status_code == 401, response.text

        _run(scenario())

    def test_bookings_create_endpoint_exists_and_returns_success(self):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                services_response = await client.get("/api/v1/services/")
                assert services_response.status_code == 200, services_response.text
                service_id = services_response.json()[0]["id"]

                response = await client.post(
                    "/api/v1/bookings/",
                    headers=headers,
                    json={
                        "service_id": service_id,
                        "booking_type": "hotel",
                        "start_date": "2026-04-15T10:00:00",
                        "end_date": "2026-04-16T10:00:00",
                        "guest_details": {"guests": 2},
                        "special_requests": "Quiet room",
                    },
                )

                assert response.status_code == 200, response.text
                assert response.json()["success"] is True

        _run(scenario())

    def test_services_list_endpoint_exists(self):
        async def scenario():
            async with ApiTestClient() as client:
                response = await client.get("/api/v1/services/")

                assert response.status_code == 200, response.text
                assert isinstance(response.json(), list)

        _run(scenario())


class TestPreservationPropertiesPropertyBased:
    @given(st.integers(min_value=0, max_value=2))
    @settings(max_examples=3, deadline=None)
    def test_bookings_list_with_pagination_property(self, skip):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.get(
                    f"/api/v1/bookings/?skip={skip}&limit=5",
                    headers=headers,
                )

                assert response.status_code == 200, response.text

        _run(scenario())
