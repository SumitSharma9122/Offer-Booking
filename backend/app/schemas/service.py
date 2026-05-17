from datetime import datetime
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, ConfigDict, Field


class ServiceBase(BaseModel):
    name: str = Field(..., min_length=2, max_length=200)
    description: Optional[str] = None
    latitude: float
    longitude: float
    address: str = Field(..., min_length=3)
    city: str = Field(..., min_length=2, max_length=100)
    state: Optional[str] = None
    country: str = "India"
    pincode: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    website: Optional[str] = None


class ServiceCreate(ServiceBase):
    type: str = Field(..., min_length=2, max_length=50)
    price_range: Optional[str] = None
    photos: List[str] = Field(default_factory=list)
    extra_data: Dict[str, Any] = Field(default_factory=dict)


class ServiceUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    website: Optional[str] = None
    price_range: Optional[str] = None
    is_active: Optional[bool] = None
    photos: Optional[List[str]] = None
    extra_data: Optional[Dict[str, Any]] = None


class ServiceResponse(ServiceBase):
    model_config = ConfigDict(from_attributes=True)

    id: str
    type: str
    owner_id: str
    avg_rating: float
    total_reviews: int
    photos: List[str] = Field(default_factory=list)
    price_range: Optional[str] = None
    extra_data: Dict[str, Any] = Field(default_factory=dict)
    status: str = "pending"
    is_active: bool
    is_featured: bool
    created_at: datetime


class ServiceFilter(BaseModel):
    service_type: Optional[str] = None
    city: Optional[str] = None
    min_price: Optional[float] = None
    max_price: Optional[float] = None
    rating: Optional[float] = Field(default=None, ge=0, le=5)
    lat: Optional[float] = None
    lng: Optional[float] = None
    radius: Optional[float] = Field(default=10, gt=0)


class HotelBase(BaseModel):
    category: Optional[str] = None
    amenities: List[str] = Field(default_factory=list)
    check_in_time: str = "14:00"
    check_out_time: str = "12:00"
    cancellation_policy: Optional[str] = None


class HotelCreate(ServiceBase, HotelBase):
    price_range: Optional[str] = None
    photos: List[str] = Field(default_factory=list)
    extra_data: Dict[str, Any] = Field(default_factory=dict)


class HotelResponse(ServiceResponse, HotelBase):
    model_config = ConfigDict(from_attributes=True)


class RoomCreate(BaseModel):
    room_type: str
    description: Optional[str] = None
    price_per_night: float = Field(..., gt=0)
    max_guests: int = Field(default=2, ge=1)
    total_rooms: int = Field(default=1, ge=1)
    amenities: List[str] = Field(default_factory=list)


class RoomResponse(RoomCreate):
    model_config = ConfigDict(from_attributes=True)

    id: str
    hotel_id: str
    available_rooms: int = Field(..., ge=0)
    photos: List[str] = Field(default_factory=list)


class CoachingBase(BaseModel):
    courses_offered: List[str] = Field(default_factory=list)
    timings: Optional[str] = None
    batch_size: Optional[int] = Field(default=None, ge=0)
    fees_structure: Dict[str, Any] = Field(default_factory=dict)
    facilities: List[str] = Field(default_factory=list)
    contact_phone: Optional[str] = None
    contact_email: Optional[str] = None


class CoachingCreate(ServiceBase, CoachingBase):
    price_range: Optional[str] = None
    photos: List[str] = Field(default_factory=list)
    extra_data: Dict[str, Any] = Field(default_factory=dict)


class CoachingResponse(ServiceResponse, CoachingBase):
    model_config = ConfigDict(from_attributes=True)


class DoctorBase(BaseModel):
    specialization: str
    qualifications: List[str] = Field(default_factory=list)
    experience_years: int = Field(default=0, ge=0)
    consultation_fee: float = Field(..., ge=0)
    languages: List[str] = Field(default_factory=lambda: ["English"])


class DoctorCreate(ServiceBase, DoctorBase):
    price_range: Optional[str] = None
    photos: List[str] = Field(default_factory=list)
    extra_data: Dict[str, Any] = Field(default_factory=dict)


class DoctorResponse(ServiceResponse, DoctorBase):
    model_config = ConfigDict(from_attributes=True)


class ReviewCreate(BaseModel):
    rating: int = Field(..., ge=1, le=5)
    comment: Optional[str] = None


class ReviewResponse(ReviewCreate):
    model_config = ConfigDict(from_attributes=True)

    id: str
    user_id: str
    service_id: str
    created_at: datetime
    user_name: str
    user_avatar: Optional[str] = None
