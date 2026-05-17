from sqlalchemy.ext.asyncio import (
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)
from sqlalchemy import inspect, text
from sqlalchemy.orm import DeclarativeBase
from contextlib import asynccontextmanager
from typing import AsyncGenerator
from fastapi import HTTPException

class Base(DeclarativeBase):
    pass

class DatabaseSessionManager:
    def __init__(self):
        self._engine = None
        self._sessionmaker = None

    @property
    def is_initialized(self) -> bool:
        return self._engine is not None and self._sessionmaker is not None

    async def init(self, database_url: str):
        """Initialize database engine and session maker."""
        self._engine = create_async_engine(
            database_url,
            echo=False,
            pool_pre_ping=True,
            pool_recycle=3600,
        )
        self._sessionmaker = async_sessionmaker(
            bind=self._engine,
            class_=AsyncSession,
            expire_on_commit=False,
        )

    async def ensure_dev_schema(self):
        """Create missing tables and patch legacy schema for local development."""
        if not self.is_initialized:
            return

        from app.core.security import get_password_hash
        from app.models.user import User  # noqa: F401
        from app.models.service import (  # noqa: F401
            Service,
            Hotel,
            Room,
            CoachingInstitute,
            Doctor,
            Review,
        )
        from app.models.booking import Booking, Payment  # noqa: F401
        from app.models.notification import (  # noqa: F401
            Notification,
            NotificationSettings,
        )

        async with self._engine.begin() as connection:
            tables = set(
                await connection.run_sync(
                    lambda sync_conn: inspect(sync_conn).get_table_names()
                )
            )

            if "users" in tables:
                user_columns = set(
                    await connection.run_sync(
                        lambda sync_conn: [
                            column["name"]
                            for column in inspect(sync_conn).get_columns("users")
                        ]
                    )
                )

                legacy_user_columns = {
                    "provider": "ALTER TABLE users ADD COLUMN provider VARCHAR(50) NULL DEFAULT 'local'",
                    "providerId": "ALTER TABLE users ADD COLUMN providerId VARCHAR(255) NULL",
                    "password_hash": "ALTER TABLE users ADD COLUMN password_hash VARCHAR(255) NULL",
                    "avatar_url": "ALTER TABLE users ADD COLUMN avatar_url VARCHAR(500) NULL",
                    "date_of_birth": "ALTER TABLE users ADD COLUMN date_of_birth DATETIME NULL",
                    "gender": "ALTER TABLE users ADD COLUMN gender VARCHAR(10) NULL",
                    "bio": "ALTER TABLE users ADD COLUMN bio TEXT NULL",
                    "location_lat": "ALTER TABLE users ADD COLUMN location_lat FLOAT NULL",
                    "location_lng": "ALTER TABLE users ADD COLUMN location_lng FLOAT NULL",
                    "address": "ALTER TABLE users ADD COLUMN address TEXT NULL",
                    "city": "ALTER TABLE users ADD COLUMN city VARCHAR(100) NULL",
                    "state": "ALTER TABLE users ADD COLUMN state VARCHAR(100) NULL",
                    "country": "ALTER TABLE users ADD COLUMN country VARCHAR(100) NULL DEFAULT 'India'",
                    "pincode": "ALTER TABLE users ADD COLUMN pincode VARCHAR(10) NULL",
                    "is_active": "ALTER TABLE users ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE",
                    "is_verified": "ALTER TABLE users ADD COLUMN is_verified BOOLEAN NOT NULL DEFAULT FALSE",
                    "email_verified_at": "ALTER TABLE users ADD COLUMN email_verified_at DATETIME NULL",
                    "phone_verified_at": "ALTER TABLE users ADD COLUMN phone_verified_at DATETIME NULL",
                    "created_at": "ALTER TABLE users ADD COLUMN created_at DATETIME NULL",
                    "updated_at": "ALTER TABLE users ADD COLUMN updated_at DATETIME NULL",
                    "last_login_at": "ALTER TABLE users ADD COLUMN last_login_at DATETIME NULL",
                    "fcm_token": "ALTER TABLE users ADD COLUMN fcm_token VARCHAR(500) NULL",
                }

                for column_name, statement in legacy_user_columns.items():
                    if column_name not in user_columns:
                        await connection.execute(text(statement))

                user_columns = set(
                    await connection.run_sync(
                        lambda sync_conn: [
                            column["name"]
                            for column in inspect(sync_conn).get_columns("users")
                        ]
                    )
                )

                if "createdAt" in user_columns:
                    await connection.execute(
                        text(
                            "ALTER TABLE users MODIFY COLUMN createdAt "
                            "DATETIME NULL DEFAULT CURRENT_TIMESTAMP"
                        )
                    )
                    await connection.execute(
                        text(
                            "UPDATE users SET created_at = COALESCE(created_at, createdAt)"
                        )
                    )
                else:
                    await connection.execute(
                        text(
                            "UPDATE users SET created_at = COALESCE(created_at, NOW())"
                        )
                    )

                if "updatedAt" in user_columns:
                    await connection.execute(
                        text(
                            "ALTER TABLE users MODIFY COLUMN updatedAt "
                            "DATETIME NULL DEFAULT CURRENT_TIMESTAMP "
                            "ON UPDATE CURRENT_TIMESTAMP"
                        )
                    )
                    await connection.execute(
                        text(
                            "UPDATE users SET updated_at = COALESCE(updated_at, updatedAt)"
                        )
                    )
                else:
                    await connection.execute(
                        text(
                            "UPDATE users SET updated_at = COALESCE(updated_at, NOW())"
                        )
                    )

                await connection.execute(
                    text(
                        "UPDATE users SET is_active = COALESCE(is_active, TRUE), "
                        "is_verified = COALESCE(is_verified, FALSE), "
                        "country = COALESCE(country, 'India')"
                    )
                )

                if "password" in user_columns:
                    rows = (
                        await connection.execute(
                            text(
                                "SELECT id, password, password_hash FROM users "
                                "WHERE password IS NOT NULL "
                                "AND (password_hash IS NULL OR password_hash = '')"
                            )
                        )
                    ).mappings().all()

                    for row in rows:
                        password_value = str(row["password"]).strip()
                        if not password_value:
                            continue

                        hashed_password = (
                            password_value
                            if password_value.startswith("$2")
                            else get_password_hash(password_value)
                        )

                        await connection.execute(
                            text(
                                "UPDATE users SET password_hash = :password_hash "
                                "WHERE id = :user_id"
                            ),
                            {
                                "password_hash": hashed_password,
                                "user_id": row["id"],
                            },
                        )

            if "bookings" in tables:
                booking_columns = set(
                    await connection.run_sync(
                        lambda sync_conn: [
                            column["name"]
                            for column in inspect(sync_conn).get_columns("bookings")
                        ]
                    )
                )

                legacy_booking_columns = {
                    "booking_number": "ALTER TABLE bookings ADD COLUMN booking_number VARCHAR(20) NULL",
                    "item_id": "ALTER TABLE bookings ADD COLUMN item_id CHAR(36) NULL",
                    "item_name": "ALTER TABLE bookings ADD COLUMN item_name VARCHAR(200) NULL",
                    "start_date": "ALTER TABLE bookings ADD COLUMN start_date DATETIME NULL",
                    "end_date": "ALTER TABLE bookings ADD COLUMN end_date DATETIME NULL",
                    "booking_date": "ALTER TABLE bookings ADD COLUMN booking_date DATETIME NULL",
                    "base_price": "ALTER TABLE bookings ADD COLUMN base_price FLOAT NULL",
                    "tax_amount": "ALTER TABLE bookings ADD COLUMN tax_amount FLOAT NULL DEFAULT 0",
                    "discount_amount": "ALTER TABLE bookings ADD COLUMN discount_amount FLOAT NULL DEFAULT 0",
                    "guest_details": "ALTER TABLE bookings ADD COLUMN guest_details JSON NULL",
                    "special_requests": "ALTER TABLE bookings ADD COLUMN special_requests TEXT NULL",
                    "cancellation_reason": "ALTER TABLE bookings ADD COLUMN cancellation_reason TEXT NULL",
                    "cancelled_at": "ALTER TABLE bookings ADD COLUMN cancelled_at DATETIME NULL",
                }

                for column_name, statement in legacy_booking_columns.items():
                    if column_name not in booking_columns:
                        await connection.execute(text(statement))

                booking_columns = set(
                    await connection.run_sync(
                        lambda sync_conn: [
                            column["name"]
                            for column in inspect(sync_conn).get_columns("bookings")
                        ]
                    )
                )

                if "service_id" in booking_columns:
                    await connection.execute(
                        text(
                            "ALTER TABLE bookings MODIFY COLUMN service_id CHAR(36) NULL"
                        )
                    )

                if "check_in" in booking_columns:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET start_date = COALESCE(start_date, check_in, created_at, NOW())"
                        )
                    )
                else:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET start_date = COALESCE(start_date, created_at, NOW())"
                        )
                    )

                if "check_out" in booking_columns:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET end_date = COALESCE(end_date, check_out)"
                        )
                    )

                if "guests" in booking_columns:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET guest_details = COALESCE(guest_details, JSON_OBJECT('guests', COALESCE(guests, 1)))"
                        )
                    )
                else:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET guest_details = COALESCE(guest_details, JSON_OBJECT('guests', 1))"
                        )
                    )

                if "notes" in booking_columns:
                    await connection.execute(
                        text(
                            "UPDATE bookings SET special_requests = COALESCE(special_requests, notes)"
                        )
                    )

                await connection.execute(
                    text(
                        "UPDATE bookings SET "
                        "booking_date = COALESCE(booking_date, created_at, NOW()), "
                        "item_id = COALESCE(item_id, service_id, id), "
                        "item_name = COALESCE(NULLIF(item_name, ''), 'Service'), "
                        "base_price = COALESCE(base_price, total_amount, 0), "
                        "tax_amount = COALESCE(tax_amount, 0), "
                        "discount_amount = COALESCE(discount_amount, 0), "
                        "status = COALESCE(status, 'pending'), "
                        "payment_status = COALESCE(payment_status, 'pending'), "
                        "created_at = COALESCE(created_at, NOW()), "
                        "updated_at = COALESCE(updated_at, NOW())"
                    )
                )

                await connection.execute(
                    text(
                        "UPDATE bookings SET booking_number = COALESCE("
                        "NULLIF(booking_number, ''), "
                        "CONCAT('BK', DATE_FORMAT(COALESCE(created_at, NOW()), '%y%m%d%H%i%s'), UPPER(SUBSTRING(REPLACE(id, '-', ''), 1, 4))))"
                        ")"
                    )
                )

            await connection.run_sync(Base.metadata.create_all)

    async def close(self):
        """Close database engine."""
        if self._engine is None:
            return
        await self._engine.dispose()
        self._engine = None
        self._sessionmaker = None

    @asynccontextmanager
    async def connect(self):
        """Connect to database."""
        if self._engine is None:
            raise Exception("DatabaseSessionManager is not initialized")
        
        async with self._engine.begin() as connection:
            try:
                yield connection
            except Exception:
                await connection.rollback()
                raise

    @asynccontextmanager
    async def session(self):
        """Get database session."""
        if self._sessionmaker is None:
            raise Exception("DatabaseSessionManager is not initialized")
        
        session = self._sessionmaker()
        try:
            yield session
        except Exception:
            await session.rollback()
            raise
        finally:
            await session.close()

    async def get_session(self) -> AsyncGenerator[AsyncSession, None]:
        """Get async session generator."""
        async with self.session() as session:
            yield session

# Global session manager
sessionmanager = DatabaseSessionManager()

# Dependency for getting database session
async def get_db_session() -> AsyncGenerator[AsyncSession, None]:
    if not sessionmanager.is_initialized:
        raise HTTPException(status_code=503, detail="Database unavailable")
    async for session in sessionmanager.get_session():
        yield session

async def get_db_session_optional() -> AsyncGenerator[AsyncSession | None, None]:
    if not sessionmanager.is_initialized:
        yield None
        return

    async for session in sessionmanager.get_session():
        yield session
