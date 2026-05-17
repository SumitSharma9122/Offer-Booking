import asyncio
from datetime import datetime, timedelta

from app.models.notification import Notification, NotificationSettings  # noqa: F401
from app.models.service import CoachingInstitute, Doctor, Hotel, Review, Room, Service  # noqa: F401
from app.models.user import User  # noqa: F401
from app.services.booking_service import BookingService


class _FakeResult:
    def __init__(self, scalar=None, items=None):
        self._scalar = scalar
        self._items = items or []

    def scalar_one_or_none(self):
        return self._scalar

    def scalars(self):
        return self

    def all(self):
        return self._items


class _FakeSession:
    def __init__(self, *, service=None, conflicts=None):
        self._service = service
        self._conflicts = conflicts or []
        self._execute_count = 0
        self.added = []

    async def execute(self, _query):
        self._execute_count += 1
        if self._execute_count == 1:
            return _FakeResult(scalar=self._service)
        return _FakeResult(items=self._conflicts)

    def add(self, instance):
        self.added.append(instance)

    async def commit(self):
        return None

    async def refresh(self, _instance):
        return None


def test_preview_service_booking_is_saved_without_foreign_key_link():
    start = datetime(2026, 4, 3, 10, 0, 0)
    end = start + timedelta(days=1)
    fake_session = _FakeSession()
    booking = asyncio.run(
        BookingService(fake_session).create_booking(
            {
                "service_id": "preview-service-123",
                "booking_type": "hotel",
                "item_name": "Preview Hotel",
                "start_date": start,
                "end_date": end,
                "guest_details": {"guests": 2},
            },
            "user-123",
        )
    )

    assert booking.service_id is None
    assert booking.item_id == "preview-service-123"
    assert booking.item_name == "Preview Hotel"
    assert fake_session.added[0] is booking
