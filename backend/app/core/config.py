import os
import json
from functools import lru_cache
from typing import List, Optional

from dotenv import load_dotenv
from pydantic import BaseModel

load_dotenv()


def _as_bool(value: str | None, default: bool) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on"}


def _as_int(value: str | None, default: int) -> int:
    if value is None:
        return default
    try:
        return int(value)
    except ValueError:
        return default


def _as_float(value: str | None, default: float) -> float:
    if value is None:
        return default
    try:
        return float(value)
    except ValueError:
        return default


def _as_list(value: str | None, default: List[str]) -> List[str]:
    if value is None or not value.strip():
        return default

    text = value.strip()
    if text.startswith("[") and text.endswith("]"):
        try:
            decoded = json.loads(text)
            if isinstance(decoded, list):
                return [
                    str(item).strip()
                    for item in decoded
                    if str(item).strip()
                ]
        except json.JSONDecodeError:
            pass

    return [
        item.strip().strip('"').strip("'")
        for item in text.strip("[]").split(",")
        if item.strip().strip('"').strip("'")
    ]


class Settings(BaseModel):
    # App Settings
    app_name: str = "Multi-Service Booking Platform"
    app_version: str = "1.0.0"
    app_env: str = "development"
    debug: bool = True

    # Database
    database_url: str = "mysql+aiomysql://root:root@localhost:3306/nearby_app_db"

    # Redis
    redis_url: str = "redis://localhost:6379/0"

    # Security
    secret_key: str = "dev-secret-key-change-this"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 7

    # CORS
    allowed_hosts: List[str] = ["*"]
    allowed_origins: List[str] = [
        "http://localhost:3000",
        "http://localhost:8080",
        "http://localhost:5173",
    ]

    # Firebase (Optional)
    firebase_credentials_path: Optional[str] = None
    google_web_client_id: Optional[str] = None
    google_client_ids: List[str] = []
    google_hosted_domain: Optional[str] = None

    # Payment
    stripe_secret_key: Optional[str] = None
    stripe_publishable_key: Optional[str] = None
    razorpay_key_id: Optional[str] = None
    razorpay_key_secret: Optional[str] = None
    razorpay_webhook_secret: Optional[str] = None
    sentry_dsn: Optional[str] = None
    sentry_environment: Optional[str] = None
    sentry_traces_sample_rate: float = 0.0

    # Email
    smtp_server: str = "smtp.gmail.com"
    smtp_port: int = 587
    smtp_username: Optional[str] = None
    smtp_password: Optional[str] = None

    # File Upload
    upload_dir: str = "uploads"
    max_file_size: int = 10 * 1024 * 1024
    allowed_extensions: List[str] = [
        "jpg",
        "jpeg",
        "png",
        "gif",
        "pdf",
        "doc",
        "docx",
    ]

    # Pagination
    default_page_size: int = 20
    max_page_size: int = 100

    @property
    def is_production(self) -> bool:
        return self.app_env.strip().lower() in {"production", "prod"}


_INSECURE_SECRET_KEYS = {
    "dev-secret-key-change-this",
    "your_super_secret_key_change_this_in_production",
}


def validate_runtime_settings(settings: Settings) -> None:
    if not settings.is_production:
        return

    if settings.secret_key in _INSECURE_SECRET_KEYS:
        raise ValueError(
            "SECRET_KEY must be overridden before running with APP_ENV=production."
        )

    if "*" in settings.allowed_hosts:
        raise ValueError(
            "ALLOWED_HOSTS cannot contain '*' when APP_ENV=production."
        )


@lru_cache()
def get_settings() -> Settings:
    return Settings(
        app_name=os.getenv("APP_NAME", "Multi-Service Booking Platform"),
        app_version=os.getenv("APP_VERSION", "1.0.0"),
        app_env=os.getenv("APP_ENV", "development"),
        debug=_as_bool(os.getenv("DEBUG"), True),
        database_url=os.getenv(
            "DATABASE_URL",
            "mysql+aiomysql://root:root@localhost:3306/nearby_app_db",
        ),
        redis_url=os.getenv("REDIS_URL", "redis://localhost:6379/0"),
        secret_key=os.getenv("SECRET_KEY", "dev-secret-key-change-this"),
        algorithm=os.getenv("ALGORITHM", "HS256"),
        access_token_expire_minutes=_as_int(
            os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES"),
            30,
        ),
        refresh_token_expire_days=_as_int(
            os.getenv("REFRESH_TOKEN_EXPIRE_DAYS"),
            7,
        ),
        allowed_hosts=_as_list(os.getenv("ALLOWED_HOSTS"), ["*"]),
        allowed_origins=_as_list(
            os.getenv("ALLOWED_ORIGINS"),
            ["http://localhost:3000", "http://localhost:8080", "http://localhost:5173"],
        ),
        firebase_credentials_path=os.getenv("FIREBASE_CREDENTIALS_PATH"),
        google_web_client_id=os.getenv("GOOGLE_WEB_CLIENT_ID"),
        google_client_ids=_as_list(os.getenv("GOOGLE_CLIENT_IDS"), []),
        google_hosted_domain=os.getenv("GOOGLE_HOSTED_DOMAIN"),
        stripe_secret_key=os.getenv("STRIPE_SECRET_KEY"),
        stripe_publishable_key=os.getenv("STRIPE_PUBLISHABLE_KEY"),
        razorpay_key_id=os.getenv("RAZORPAY_KEY_ID"),
        razorpay_key_secret=os.getenv("RAZORPAY_KEY_SECRET"),
        razorpay_webhook_secret=os.getenv("RAZORPAY_WEBHOOK_SECRET"),
        sentry_dsn=os.getenv("SENTRY_DSN"),
        sentry_environment=os.getenv("SENTRY_ENVIRONMENT"),
        sentry_traces_sample_rate=_as_float(
            os.getenv("SENTRY_TRACES_SAMPLE_RATE"),
            0.0,
        ),
        smtp_server=os.getenv("SMTP_SERVER", "smtp.gmail.com"),
        smtp_port=_as_int(os.getenv("SMTP_PORT"), 587),
        smtp_username=os.getenv("SMTP_USERNAME"),
        smtp_password=os.getenv("SMTP_PASSWORD"),
        upload_dir=os.getenv("UPLOAD_DIR", "uploads"),
        max_file_size=_as_int(os.getenv("MAX_FILE_SIZE"), 10 * 1024 * 1024),
        allowed_extensions=_as_list(
            os.getenv("ALLOWED_EXTENSIONS"),
            ["jpg", "jpeg", "png", "gif", "pdf", "doc", "docx"],
        ),
        default_page_size=_as_int(os.getenv("DEFAULT_PAGE_SIZE"), 20),
        max_page_size=_as_int(os.getenv("MAX_PAGE_SIZE"), 100),
    )
