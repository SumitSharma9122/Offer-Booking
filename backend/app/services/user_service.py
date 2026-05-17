from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime, timezone
from typing import Optional
import uuid

from app.core import dev_store
from app.models.user import User
from app.schemas.user import GoogleLoginRequest, UserCreate, UserUpdate
from app.core.security import get_password_hash, verify_password


class UserService:
    def __init__(self, db: AsyncSession | None):
        self.db = db
    
    async def get_user_by_email(self, email: str) -> Optional[User]:
        if self.db is None:
            return dev_store.get_user_by_email(email)
        result = await self.db.execute(
            select(User).where(User.email == email)
        )
        return result.scalar_one_or_none()
    
    async def get_user_by_id(self, user_id: str) -> Optional[User]:
        if self.db is None:
            return dev_store.get_user_by_id(user_id)
        result = await self.db.execute(
            select(User).where(User.id == user_id)
        )
        return result.scalar_one_or_none()
    
    async def get_users(self, skip: int = 0, limit: int = 20):
        if self.db is None:
            return dev_store.list_users(skip=skip, limit=limit)
        result = await self.db.execute(
            select(User).offset(skip).limit(limit)
        )
        return result.scalars().all()
    
    async def create_user(self, user_data: UserCreate) -> User:
        if self.db is None:
            return dev_store.create_user(user_data)

        hashed_password = get_password_hash(user_data.password)
        
        user = User(
            id=str(uuid.uuid4()),
            name=user_data.name,
            email=user_data.email,
            phone=user_data.phone,
            provider="local",
            password_hash=hashed_password,
            role=user_data.role if user_data.role else "user"
        )
        
        self.db.add(user)
        await self.db.commit()
        await self.db.refresh(user)
        return user
    
    async def update_user(self, user_id: str, user_data: UserUpdate) -> Optional[User]:
        if self.db is None:
            return dev_store.update_user(user_id, user_data)

        user = await self.get_user_by_id(user_id)
        if not user:
            return None
        
        update_data = user_data.model_dump(exclude_unset=True)
        for key, value in update_data.items():
            setattr(user, key, value)
        
        user.updated_at = datetime.now(timezone.utc)
        await self.db.commit()
        await self.db.refresh(user)
        return user
    
    async def delete_user(self, user_id: str) -> bool:
        if self.db is None:
            return dev_store.delete_user(user_id)

        user = await self.get_user_by_id(user_id)
        if not user:
            return False
        
        await self.db.delete(user)
        await self.db.commit()
        return True
    
    async def authenticate_user(self, email: str, password: str) -> Optional[User]:
        if self.db is None:
            return dev_store.authenticate_user(email, password)

        user = await self.get_user_by_email(email)
        if not user:
            return None
        password_hash = user.password_hash if hasattr(user, "password_hash") else user.get("password_hash", "")
        if not verify_password(password, password_hash):
            return None
        return user
    
    async def update_last_login(self, user_id: str):
        if self.db is None:
            dev_store.update_last_login(user_id)
            return

        user = await self.get_user_by_id(user_id)
        if user:
            user.last_login_at = datetime.now(timezone.utc)
            await self.db.commit()

    async def upsert_google_user(
        self,
        *,
        email: str,
        name: str,
        provider_id: str,
        avatar_url: Optional[str] = None,
    ) -> User:
        if self.db is None:
            return dev_store.upsert_google_user(
                email=email,
                name=name,
                provider_id=provider_id,
                avatar_url=avatar_url,
            )

        user = await self.get_user_by_email(email)
        if user:
            user.name = name or user.name
            user.provider = "google"
            user.provider_id = provider_id
            user.avatar_url = avatar_url or user.avatar_url
            user.is_verified = True
            user.email_verified_at = user.email_verified_at or datetime.now(timezone.utc)
            user.updated_at = datetime.now(timezone.utc)
            await self.db.commit()
            await self.db.refresh(user)
            return user

        user = User(
            id=str(uuid.uuid4()),
            name=name,
            email=email,
            provider="google",
            provider_id=provider_id,
            avatar_url=avatar_url,
            password_hash=get_password_hash(uuid.uuid4().hex),
            role="user",
            is_verified=True,
            email_verified_at=datetime.now(timezone.utc),
        )

        self.db.add(user)
        await self.db.commit()
        await self.db.refresh(user)
        return user
