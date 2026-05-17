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


class TestAuthenticatedAPIEndpoints:
    def test_my_bookings_endpoint_returns_200_for_authenticated_user(self):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.get(
                    "/api/v1/bookings/my-bookings",
                    headers=headers,
                )

                assert response.status_code == 200, response.text
                assert isinstance(response.json(), list)

        _run(scenario())

    def test_users_me_get_endpoint_returns_profile_for_authenticated_user(self):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.get("/api/v1/users/me", headers=headers)

                assert response.status_code == 200, response.text
                assert response.json()["email"] == "demo@offerbooking.app"

        _run(scenario())

    def test_users_me_put_endpoint_updates_profile_for_authenticated_user(self):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.put(
                    "/api/v1/users/me",
                    headers=headers,
                    json={
                        "name": "Updated Demo User",
                        "phone": "+91 9000000000",
                        "bio": "Focused booking tester",
                    },
                )

                assert response.status_code == 200, response.text
                payload = response.json()
                assert payload["name"] == "Updated Demo User"
                assert payload["phone"] == "+91 9000000000"

        _run(scenario())


class TestAuthenticatedAPIEndpointsPropertyBased:
    @given(
        st.text(
            alphabet=st.characters(blacklist_categories=("Cc", "Cs")),
            max_size=20,
        )
    )
    @settings(max_examples=5, deadline=None)
    def test_my_bookings_endpoint_accepts_extra_query_parameters(self, query_param):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.get(
                    "/api/v1/bookings/my-bookings",
                    headers=headers,
                    params={"param": query_param},
                )

                assert response.status_code == 200, response.text

        _run(scenario())

    @given(
        st.dictionaries(
            st.sampled_from(["name", "phone", "bio", "address", "city"]),
            st.text(min_size=1, max_size=30),
            min_size=1,
            max_size=3,
        )
    )
    @settings(max_examples=5, deadline=None)
    def test_users_me_put_endpoint_handles_supported_profile_shapes(self, user_data):
        async def scenario():
            async with ApiTestClient() as client:
                headers = await login_and_get_headers(
                    client,
                    email="demo@offerbooking.app",
                    password="Demo@123",
                )
                response = await client.put(
                    "/api/v1/users/me",
                    headers=headers,
                    json=user_data,
                )

                assert response.status_code in {200, 422}, response.text

        _run(scenario())
