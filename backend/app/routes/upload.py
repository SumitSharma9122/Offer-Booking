from pathlib import Path
from uuid import uuid4

from fastapi import APIRouter, File, UploadFile

router = APIRouter()


@router.post("/photo")
async def upload_photo(photo: UploadFile = File(...)):
    extension = Path(photo.filename or "upload.jpg").suffix or ".jpg"
    asset_id = uuid4().hex
    return {
        "url": f"https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800&sig={asset_id}{extension}"
    }
