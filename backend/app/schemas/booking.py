from pydantic import BaseModel, Field, field_validator
from typing import Optional, List
from datetime import datetime


class BookingBase(BaseModel):
    booking_type: str
    service_id: str
    item_id: Optional[str] = None
    item_name: Optional[str] = None
    start_date: datetime
    end_date: Optional[datetime] = None
    guest_details: dict = Field(default_factory=dict)
    special_requests: Optional[str] = None


class BookingCreate(BookingBase):
    @field_validator("end_date")
    @classmethod
    def end_date_after_start(cls, value: Optional[datetime], info):
        start_date = info.data.get("start_date")
        if value and start_date and value <= start_date:
            raise ValueError("end_date must be after start_date")
        return value


class BookingUpdate(BaseModel):
    status: Optional[str] = None
    start_date: Optional[datetime] = None
    end_date: Optional[datetime] = None
    special_requests: Optional[str] = None


class BookingResponse(BookingBase):
    id: str
    booking_number: str
    user_id: str
    item_name: Optional[str] = None
    base_price: float
    tax_amount: float
    discount_amount: float
    total_amount: float
    status: str
    payment_status: str
    created_at: datetime
    cancelled_at: Optional[datetime] = None
    
    # Related data
    service_name: Optional[str] = None
    service_type: Optional[str] = None
    user_name: Optional[str] = None
    
    class Config:
        from_attributes = True


class PaymentCreate(BaseModel):
    payment_method: str
    gateway: str
    amount: float


class PaymentOrderResponse(BaseModel):
    provider: str
    gateway: str
    order_id: str
    amount: float
    amount_paise: int
    currency: str
    key_id: Optional[str] = None
    booking_id: str
    payment_method: str
    merchant_name: str
    description: str


class PaymentVerificationCreate(PaymentCreate):
    order_id: str
    payment_id: str
    signature: str


class PaymentResponse(BaseModel):
    id: str
    booking_id: str
    amount: float
    currency: str
    payment_method: str
    gateway: str
    status: str
    created_at: datetime
    paid_at: Optional[datetime] = None
    
    class Config:
        from_attributes = True


class BookingFilter(BaseModel):
    status: Optional[str] = None
    booking_type: Optional[str] = None
    start_date: Optional[datetime] = None
    end_date: Optional[datetime] = None
