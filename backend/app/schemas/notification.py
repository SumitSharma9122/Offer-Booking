from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from datetime import datetime
from uuid import UUID

class NotificationBase(BaseModel):
    title: str = Field(..., max_length=255)
    body: str
    notification_type: str = Field(default="general")
    data: Optional[Dict[str, Any]] = None

class NotificationCreate(NotificationBase):
    user_id: str

class NotificationResponse(NotificationBase):
    id: str
    user_id: str
    is_read: bool
    read_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True

class NotificationListResponse(BaseModel):
    success: bool = True
    data: dict

class NotificationSettingsBase(BaseModel):
    email_notifications: bool = True
    push_notifications: bool = True
    booking_updates: bool = True
    offers_and_deals: bool = True
    marketing_emails: bool = False

class NotificationSettings(NotificationSettingsBase):
    id: str
    user_id: str
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True

class NotificationSettingsUpdate(NotificationSettingsBase):
    pass

class FCMTokenUpdate(BaseModel):
    fcm_token: str