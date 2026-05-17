from sqlalchemy import Column, String, Text, Boolean, DateTime, ForeignKey, JSON
from sqlalchemy.orm import relationship
from datetime import datetime
import uuid

from app.core.database import Base
from app.models.db_types import uuid_char

class Notification(Base):
    __tablename__ = "notifications"

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        uuid_char(),
        ForeignKey("users.id"),
        nullable=False,
        index=True,
    )
    
    # Notification content
    title = Column(String(255), nullable=False)
    body = Column(Text, nullable=False)
    notification_type = Column(String(50), default="general")  # booking, offer, reminder, general
    data = Column(JSON, nullable=True)  # Additional data for deep linking
    
    # Status
    is_read = Column(Boolean, default=False)
    read_at = Column(DateTime, nullable=True)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # Relationships
    user = relationship("User", back_populates="notifications")

class NotificationSettings(Base):
    __tablename__ = "notification_settings"

    id = Column(uuid_char(), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        uuid_char(),
        ForeignKey("users.id"),
        nullable=False,
        unique=True,
        index=True,
    )
    
    # Notification preferences
    email_notifications = Column(Boolean, default=True)
    push_notifications = Column(Boolean, default=True)
    booking_updates = Column(Boolean, default=True)
    offers_and_deals = Column(Boolean, default=True)
    marketing_emails = Column(Boolean, default=False)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # Relationships
    user = relationship("User", back_populates="notification_settings")
