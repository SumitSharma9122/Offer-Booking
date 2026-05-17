from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.responses import JSONResponse
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime, timezone
import httpx

from app.core.config import get_settings
from app.core import dev_store
from app.core.database import get_db_session_optional
from app.core.security import (
    create_access_token, 
    create_refresh_token,
    verify_token
)
from app.schemas.user import (
    GoogleLoginRequest,
    UserCreate,
    UserResponse,
    Token,
    RefreshToken,
)
from app.services.user_service import UserService

router = APIRouter()
settings = get_settings()


from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

security = HTTPBearer(auto_error=False)


def _user_value(user, key: str):
    if isinstance(user, dict):
        return user.get(key)
    return getattr(user, key, None)


def _user_payload(user) -> dict:
    return {
        "id": _user_value(user, "id"),
        "name": _user_value(user, "name"),
        "email": _user_value(user, "email"),
        "phone": _user_value(user, "phone"),
        "role": _user_value(user, "role"),
        "avatar_url": _user_value(user, "avatar_url"),
        "is_active": _user_value(user, "is_active"),
        "is_verified": _user_value(user, "is_verified"),
        "created_at": _user_value(user, "created_at"),
        "updated_at": _user_value(user, "updated_at"),
    }


async def _verify_google_id_token(id_token: str) -> dict:
    async with httpx.AsyncClient(timeout=10) as client:
        response = await client.get(
            "https://oauth2.googleapis.com/tokeninfo",
            params={"id_token": id_token},
        )

    if response.status_code != 200:
        raise HTTPException(status_code=401, detail="Invalid Google token")

    token_info = response.json()
    audience = token_info.get("aud")
    allowed_client_ids = list(settings.google_client_ids)
    if settings.google_web_client_id and settings.google_web_client_id not in allowed_client_ids:
        allowed_client_ids.append(settings.google_web_client_id)

    if allowed_client_ids and audience not in allowed_client_ids:
        raise HTTPException(status_code=401, detail="Google client ID mismatch")

    hosted_domain = token_info.get("hd")
    if settings.google_hosted_domain and hosted_domain != settings.google_hosted_domain:
        raise HTTPException(status_code=403, detail="Google account domain not allowed")

    if token_info.get("email_verified") not in ("true", True):
        raise HTTPException(status_code=401, detail="Google email is not verified")

    return token_info

async def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(security),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get current authenticated user."""
    if credentials is None:
        raise HTTPException(status_code=401, detail="Not authenticated")

    token = credentials.credentials
    user_id = verify_token(token)
    if not user_id:
        raise HTTPException(status_code=401, detail="Invalid token")
    
    user_service = UserService(db)
    user = await user_service.get_user_by_id(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user


@router.post("/register", response_model=UserResponse)
async def register(
    user_data: UserCreate,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Register a new user."""
    user_service = UserService(db)
    
    # Check if user already exists
    if await user_service.get_user_by_email(user_data.email):
        return JSONResponse(
            status_code=status.HTTP_400_BAD_REQUEST,
            content={"message": "Email already registered"},
        )
    
    # Create user
    user = await user_service.create_user(user_data)
    return user


@router.post("/login")
async def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Login user and return access token."""
    user_service = UserService(db)
    
    user = await user_service.authenticate_user(form_data.username, form_data.password)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    if not _user_value(user, "is_active"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User account is deactivated"
        )
    
    user_id = _user_value(user, "id")
    access_token = create_access_token(data={"sub": str(user_id)})
    refresh_token = create_refresh_token(data={"sub": str(user_id)})
    
    await user_service.update_last_login(user_id)
    
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer",
        "user": _user_payload(user),
    }


@router.post("/google")
async def google_login(
    google_data: GoogleLoginRequest,
    db: AsyncSession | None = Depends(get_db_session_optional),
):
    """Authenticate with Google and return application tokens."""
    token_info = await _verify_google_id_token(google_data.id_token)

    email = token_info.get("email")
    name = token_info.get("name")
    subject = token_info.get("sub")
    picture = token_info.get("picture")

    if not email or not name or not subject:
        raise HTTPException(status_code=401, detail="Incomplete Google profile")

    user_service = UserService(db)
    user = await user_service.upsert_google_user(
        email=email,
        name=name,
        provider_id=subject,
        avatar_url=picture,
    )

    user_id = _user_value(user, "id")
    access_token = create_access_token(data={"sub": str(user_id)})
    refresh_token = create_refresh_token(data={"sub": str(user_id)})
    await user_service.update_last_login(user_id)

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer",
        "user": _user_payload(user),
    }


@router.post("/refresh")
async def refresh_token(
    refresh_data: RefreshToken,
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Refresh access token."""
    user_id = verify_token(refresh_data.refresh_token, token_type="refresh")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token"
        )
    
    user_service = UserService(db)
    user = await user_service.get_user_by_id(user_id)
    
    if not user or not _user_value(user, "is_active"):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found or inactive"
        )
    
    user_id = _user_value(user, "id")
    new_access_token = create_access_token(data={"sub": str(user_id)})
    new_refresh_token = create_refresh_token(data={"sub": str(user_id)})
    
    return {
        "access_token": new_access_token,
        "refresh_token": new_refresh_token,
        "token_type": "bearer"
    }


@router.get("/me", response_model=UserResponse)
async def get_me(
    current_user = Depends(get_current_user)
):
    """Get current authenticated user."""
    return current_user

@router.post("/fcm-token")
async def update_fcm_token(
    fcm_data: dict,
    current_user = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Update FCM token for push notifications"""
    fcm_token = fcm_data.get("fcm_token")
    if not fcm_token:
        raise HTTPException(
            status_code=400,
            detail="FCM token is required"
        )
    
    # Update user's FCM token
    if isinstance(current_user, dict):
        dev_store.update_fcm_token(current_user["id"], fcm_token)
    else:
        current_user.fcm_token = fcm_token
        current_user.updated_at = datetime.now(timezone.utc)
        if db is not None:
            await db.commit()
    
    return {"success": True, "message": "FCM token updated"}
