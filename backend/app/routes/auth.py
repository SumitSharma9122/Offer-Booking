from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Body, Header, HTTPException

router = APIRouter()

def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


_USERS: list[dict] = [
    {
        "id": "usr_customer_demo",
        "name": "Rahul Sharma",
        "email": "user@example.com",
        "phone": "9876543210",
        "role": "user",
        "password": "user123",
        "created_at": "2026-05-01T09:00:00Z",
    },
    {
        "id": "usr_vendor_demo",
        "name": "Neha Verma",
        "email": "vendor@example.com",
        "phone": "9876500011",
        "role": "vendor",
        "password": "vendor123",
        "created_at": "2026-05-02T09:00:00Z",
    },
    {
        "id": "usr_admin_demo",
        "name": "Admin User",
        "email": "admin@example.com",
        "phone": "9876500099",
        "role": "admin",
        "password": "admin123",
        "created_at": "2026-05-03T09:00:00Z",
    },
]


def _public_user(user: dict) -> dict:
    return {
        "id": user["id"],
        "name": user["name"],
        "email": user["email"],
        "phone": user["phone"],
        "role": user["role"],
        "created_at": user["created_at"],
    }


def _token_for(user: dict) -> str:
    return f"demo-token::{user['id']}"


def _find_user_by_token(authorization: str | None) -> dict | None:
    if not authorization:
        return None

    token = authorization.replace("Bearer ", "").strip()
    if not token.startswith("demo-token::"):
        return None

    user_id = token.split("::", 1)[1]
    return next((user for user in _USERS if user["id"] == user_id), None)


@router.post("/login")
def login(payload: dict = Body(...)):
    email = str(payload.get("email", "")).strip().lower()
    password = str(payload.get("password", ""))

    user = next(
        (
            item
            for item in _USERS
            if item["email"].lower() == email and item["password"] == password
        ),
        None,
    )

    if user is None:
        raise HTTPException(status_code=401, detail="Invalid credentials")

    return {
        "token": _token_for(user),
        "user": _public_user(user),
    }


@router.post("/register")
def register(payload: dict = Body(...)):
    email = str(payload.get("email", "")).strip().lower()
    if not email:
        raise HTTPException(status_code=400, detail="Email is required")

    if any(item["email"].lower() == email for item in _USERS):
        raise HTTPException(status_code=400, detail="Email already registered")

    role = str(payload.get("role", "user")).strip().lower()
    if role not in {"user", "vendor", "admin"}:
        role = "user"

    user = {
        "id": str(uuid.uuid4()),
        "name": str(payload.get("name", "User")).strip() or "User",
        "email": email,
        "phone": str(payload.get("phone", "")).strip(),
        "role": role,
        "password": str(payload.get("password", "")),
        "created_at": _utc_now_iso(),
    }
    _USERS.append(user)

    return {
        "token": _token_for(user),
        "user": _public_user(user),
    }


@router.get("/me")
def get_me(authorization: str | None = Header(default=None)):
    user = _find_user_by_token(authorization)
    if user is None:
        raise HTTPException(status_code=401, detail="Not authenticated")
    return {"user": _public_user(user)}
