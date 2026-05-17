import os
import uuid
from typing import Optional


def generate_unique_filename(original_filename: str) -> str:
    """Generate unique filename while preserving extension."""
    ext = os.path.splitext(original_filename)[1]
    return f"{uuid.uuid4()}{ext}"


def validate_file_extension(filename: str, allowed_extensions: list) -> bool:
    """Validate file extension."""
    ext = filename.rsplit('.', 1)[-1].lower()
    return ext in allowed_extensions


def get_file_size(file_path: str) -> int:
    """Get file size in bytes."""
    return os.path.getsize(file_path)


def create_directory_if_not_exists(directory: str):
    """Create directory if it doesn't exist."""
    os.makedirs(directory, exist_ok=True)
