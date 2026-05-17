from sqlalchemy import Column, String, Text, Float, Integer, Boolean, DateTime, ForeignKey
from sqlalchemy.dialects.mysql import JSON
from sqlalchemy.orm import relationship
from datetime import datetime
import uuid

from app.core.database import Base
from app.models.db_types import uuid_char

class Booking(Base):
    __tablename__ = "bookings"

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    booking_number = Column(String(20), unique=True, nullable=False, index=True)
    
    # User and Service
    user_id = Column(uuid_char(), ForeignKey("users.id"), nullable=False)
    service_id = Column(uuid_char(), ForeignKey("services.id"), nullable=True)
    
    # Booking Details
    booking_type = Column(String(50), nullable=False)  # hotel, coaching, doctor, etc.
    item_id = Column(uuid_char(), nullable=True)
    item_name = Column(String(200), nullable=True)
    
    # Dates
    start_date = Column(DateTime, nullable=False)
    end_date = Column(DateTime, nullable=True)
    booking_date = Column(DateTime, default=datetime.utcnow)
    
    # Pricing
    base_price = Column(Float, nullable=False)
    tax_amount = Column(Float, default=0.0)
    discount_amount = Column(Float, default=0.0)
    total_amount = Column(Float, nullable=False)
    
    # Status
    status = Column(String(20), default="pending")  # pending, confirmed, cancelled, completed
    payment_status = Column(String(20), default="pending")  # pending, paid, failed, refunded
    
    # Additional
    guest_details = Column(JSON, default={})
    special_requests = Column(Text, nullable=True)
    cancellation_reason = Column(Text, nullable=True)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    cancelled_at = Column(DateTime, nullable=True)
    
    # Relationships
    user = relationship("User", back_populates="bookings")
    service = relationship("Service", back_populates="bookings")
    payment = relationship("Payment", back_populates="booking", uselist=False)


class Payment(Base):
    __tablename__ = "payments"

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    booking_id = Column(uuid_char(), ForeignKey("bookings.id"), nullable=False)
    
    # Payment Details
    amount = Column(Float, nullable=False)
    currency = Column(String(3), default="INR")
    payment_method = Column(String(50), nullable=True)
    
    # Gateway
    gateway = Column(String(20), nullable=True)
    gateway_transaction_id = Column(String(100), nullable=True)
    gateway_payment_id = Column(String(100), nullable=True)
    
    # Status
    status = Column(String(20), default="pending")
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    paid_at = Column(DateTime, nullable=True)
    
    # Relationships
    booking = relationship("Booking", back_populates="payment")
