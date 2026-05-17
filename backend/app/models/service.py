from datetime import datetime
import uuid

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    Column,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
)
from sqlalchemy.ext.mutable import MutableDict, MutableList
from sqlalchemy.orm import relationship

from app.core.database import Base
from app.models.db_types import uuid_char


class Service(Base):
    __tablename__ = "services"
    __table_args__ = (
        CheckConstraint("avg_rating >= 0 AND avg_rating <= 5", name="ck_services_avg_rating_range"),
        CheckConstraint("total_reviews >= 0", name="ck_services_total_reviews_non_negative"),
    )

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    type = Column(String(50), nullable=False)  # hotel, coaching, doctor, pg, library, store
    name = Column(String(200), nullable=False)
    description = Column(Text, nullable=True)

    # Location
    latitude = Column(Float, nullable=False)
    longitude = Column(Float, nullable=False)
    address = Column(Text, nullable=False)
    city = Column(String(100), nullable=False)
    state = Column(String(100), nullable=True)
    country = Column(String(100), default="India")
    pincode = Column(String(10), nullable=True)

    # Contact
    phone = Column(String(20), nullable=True)
    email = Column(String(255), nullable=True)
    website = Column(String(500), nullable=True)

    # Owner
    owner_id = Column(uuid_char(), ForeignKey("users.id"), nullable=False)

    # Ratings
    avg_rating = Column(Float, default=0.0)
    total_reviews = Column(Integer, default=0)

    # Media
    photos = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    videos = Column(MutableList.as_mutable(JSON), default=list, nullable=False)

    # Pricing
    price_range = Column(String(50), nullable=True)

    # Status
    status = Column(String(20), default="pending")  # pending, approved, rejected, suspended
    is_active = Column(Boolean, default=True)
    is_featured = Column(Boolean, default=False)

    # Metadata
    extra_data = Column(MutableDict.as_mutable(JSON), default=dict, nullable=False)

    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    verified_at = Column(DateTime, nullable=True)

    # Relationships
    owner = relationship("User", back_populates="services")
    bookings = relationship("Booking", back_populates="service")
    reviews = relationship("Review", back_populates="service")
    hotel = relationship(
        "Hotel",
        back_populates="service",
        uselist=False,
        cascade="all, delete-orphan",
        single_parent=True,
    )
    coaching_institute = relationship(
        "CoachingInstitute",
        back_populates="service",
        uselist=False,
        cascade="all, delete-orphan",
        single_parent=True,
    )
    doctor = relationship(
        "Doctor",
        back_populates="service",
        uselist=False,
        cascade="all, delete-orphan",
        single_parent=True,
    )


class Hotel(Base):
    __tablename__ = "hotels"

    id = Column(uuid_char(), ForeignKey("services.id", ondelete="CASCADE"), primary_key=True)
    category = Column(String(50), nullable=True)  # luxury, business, budget
    amenities = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    check_in_time = Column(String(10), default="14:00")
    check_out_time = Column(String(10), default="12:00")
    cancellation_policy = Column(Text, nullable=True)

    # Relationships
    service = relationship("Service", back_populates="hotel", uselist=False)
    rooms = relationship("Room", back_populates="hotel")


class Room(Base):
    __tablename__ = "rooms"
    __table_args__ = (
        CheckConstraint("price_per_night >= 0", name="ck_rooms_price_non_negative"),
        CheckConstraint("max_guests >= 1", name="ck_rooms_max_guests_positive"),
        CheckConstraint("total_rooms >= 1", name="ck_rooms_total_rooms_positive"),
        CheckConstraint("available_rooms >= 0", name="ck_rooms_available_rooms_non_negative"),
        CheckConstraint("available_rooms <= total_rooms", name="ck_rooms_available_rooms_within_total"),
    )

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    hotel_id = Column(uuid_char(), ForeignKey("hotels.id", ondelete="CASCADE"), nullable=False)
    room_type = Column(String(100), nullable=False)
    description = Column(Text, nullable=True)
    price_per_night = Column(Float, nullable=False)
    max_guests = Column(Integer, default=2)
    total_rooms = Column(Integer, default=1)
    available_rooms = Column(Integer, default=1)
    amenities = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    photos = Column(MutableList.as_mutable(JSON), default=list, nullable=False)

    # Relationships
    hotel = relationship("Hotel", back_populates="rooms")


class CoachingInstitute(Base):
    __tablename__ = "coaching_institutes"
    __table_args__ = (
        CheckConstraint("batch_size IS NULL OR batch_size >= 0", name="ck_coaching_batch_size_non_negative"),
    )

    id = Column(uuid_char(), ForeignKey("services.id", ondelete="CASCADE"), primary_key=True)
    courses_offered = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    timings = Column(String(100), nullable=True)
    batch_size = Column(Integer, nullable=True)
    fees_structure = Column(MutableDict.as_mutable(JSON), default=dict, nullable=False)
    facilities = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    contact_phone = Column(String(20), nullable=True)
    contact_email = Column(String(255), nullable=True)

    # Relationships
    service = relationship("Service", back_populates="coaching_institute", uselist=False)


class Doctor(Base):
    __tablename__ = "doctors"
    __table_args__ = (
        CheckConstraint("experience_years >= 0", name="ck_doctors_experience_non_negative"),
        CheckConstraint("consultation_fee >= 0", name="ck_doctors_consultation_fee_non_negative"),
    )

    id = Column(uuid_char(), ForeignKey("services.id", ondelete="CASCADE"), primary_key=True)
    specialization = Column(String(100), nullable=False)
    qualifications = Column(MutableList.as_mutable(JSON), default=list, nullable=False)
    experience_years = Column(Integer, default=0)
    consultation_fee = Column(Float, nullable=False)
    available_slots = Column(MutableDict.as_mutable(JSON), default=dict, nullable=False)
    languages = Column(MutableList.as_mutable(JSON), default=lambda: ["English"], nullable=False)

    # Relationships
    service = relationship("Service", back_populates="doctor", uselist=False)


class Review(Base):
    __tablename__ = "reviews"
    __table_args__ = (
        CheckConstraint("rating >= 1 AND rating <= 5", name="ck_reviews_rating_range"),
    )

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    service_id = Column(uuid_char(), ForeignKey("services.id"), nullable=False)
    user_id = Column(uuid_char(), ForeignKey("users.id"), nullable=False)
    rating = Column(Integer, nullable=False)  # 1-5
    comment = Column(Text, nullable=True)
    photos = Column(MutableList.as_mutable(JSON), default=list, nullable=False)

    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    service = relationship("Service", back_populates="reviews")
    user = relationship("User", back_populates="reviews")
