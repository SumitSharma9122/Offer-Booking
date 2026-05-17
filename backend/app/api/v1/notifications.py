from fastapi import APIRouter, Body, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update, delete, func
from typing import List
from datetime import datetime, timezone

from app.core import dev_store
from app.core.database import get_db_session_optional
from app.models.user import User
from app.models.notification import Notification, NotificationSettings
from app.schemas.notification import (
    NotificationCreate, 
    NotificationResponse, 
    NotificationListResponse,
    NotificationSettings as NotificationSettingsSchema,
    NotificationSettingsUpdate,
    FCMTokenUpdate
)
from app.api.v1.auth import get_current_user

router = APIRouter(prefix="/notifications", tags=["notifications"])

@router.get("/list")
async def get_notifications(
    skip: int = 0,
    limit: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get user notifications"""
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    if db is None:
        return {
            "success": True,
            "data": dev_store.get_notifications(user_id, skip, limit),
        }

    # Get notifications for current user
    stmt = (
        select(Notification)
        .where(Notification.user_id == user_id)
        .order_by(Notification.created_at.desc())
        .offset(skip)
        .limit(limit)
    )
    
    result = await db.execute(stmt)
    notifications = result.scalars().all()
    
    # Count unread notifications
    unread_count = await db.execute(
        select(func.count(Notification.id))
        .where(
            Notification.user_id == user_id,
            Notification.is_read == False
        )
    )
    unread_count = unread_count.scalar() or 0
    
    # Convert notifications to dict
    notifications_list = []
    for notification in notifications:
        notifications_list.append({
            "id": str(notification.id),
            "title": notification.title,
            "body": notification.body,
            "notification_type": notification.notification_type,
            "is_read": notification.is_read,
            "created_at": notification.created_at.isoformat() if notification.created_at else None,
            "read_at": notification.read_at.isoformat() if notification.read_at else None
        })
    
    return {
        "success": True,
        "data": {
            "items": notifications_list,
            "unread_count": unread_count,
            "total": len(notifications)
        }
    }

@router.put("/mark-read")
async def mark_notifications_read(
    payload: list | dict = Body(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Mark notifications as read"""
    if db is None:
        user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
        notification_ids = payload
        if isinstance(payload, dict):
            notification_ids = payload.get("notification_ids") or payload.get("ids") or []
        if not isinstance(notification_ids, list):
            notification_ids = []
        notification_ids = [str(notification_id) for notification_id in notification_ids if notification_id]
        dev_store.mark_notifications_read(user_id, notification_ids)
        return {"success": True, "message": "Notifications marked as read"}

    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    notification_ids = payload
    if isinstance(payload, dict):
        notification_ids = payload.get("notification_ids") or payload.get("ids") or []

    if not isinstance(notification_ids, list):
        notification_ids = []

    notification_ids = [str(notification_id) for notification_id in notification_ids if notification_id]

    if not notification_ids:
        raise HTTPException(
            status_code=400,
            detail="No notification IDs provided"
        )
    
    # Update notifications as read
    stmt = (
        update(Notification)
        .where(
            Notification.id.in_(notification_ids),
            Notification.user_id == user_id
        )
        .values(is_read=True, read_at=datetime.now(timezone.utc))
    )
    
    await db.execute(stmt)
    await db.commit()
    
    return {"success": True, "message": "Notifications marked as read"}

@router.put("/mark-all-read")
async def mark_all_notifications_read(
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Mark all notifications as read for current user"""
    if db is None:
        user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
        dev_store.mark_all_notifications_read(user_id)
        return {"success": True, "message": "All notifications marked as read"}

    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    stmt = (
        update(Notification)
        .where(
            Notification.user_id == user_id,
            Notification.is_read == False
        )
        .values(is_read=True, read_at=datetime.now(timezone.utc))
    )
    
    await db.execute(stmt)
    await db.commit()
    
    return {"success": True, "message": "All notifications marked as read"}

@router.delete("/{notification_id}")
async def delete_notification(
    notification_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Delete a notification"""
    if db is None:
        user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
        deleted = dev_store.delete_notification(user_id, notification_id)
        if not deleted:
            raise HTTPException(
                status_code=404,
                detail="Notification not found"
            )
        return {"success": True, "message": "Notification deleted"}

    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    # Get the notification
    stmt = select(Notification).where(
        Notification.id == notification_id,
        Notification.user_id == user_id
    )
    result = await db.execute(stmt)
    notification = result.scalar_one_or_none()
    
    if not notification:
        raise HTTPException(
            status_code=404,
            detail="Notification not found"
        )
    
    # Delete the notification
    await db.delete(notification)
    await db.commit()
    
    return {"success": True, "message": "Notification deleted"}

@router.get("/settings")
async def get_notification_settings(
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Get notification settings for current user"""
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    if db is None:
        return {
            "success": True,
            "data": dev_store.get_notification_settings(user_id),
        }

    # Get or create notification settings
    stmt = select(NotificationSettings).where(NotificationSettings.user_id == user_id)
    result = await db.execute(stmt)
    settings = result.scalar_one_or_none()
    
    if not settings:
        # Create default settings
        settings = NotificationSettings(
            user_id=user_id,
            email_notifications=True,
            push_notifications=True,
            booking_updates=True,
            offers_and_deals=True,
            marketing_emails=False
        )
        db.add(settings)
        await db.commit()
        await db.refresh(settings)
    
    return {
        "success": True,
        "data": {
            "email_notifications": settings.email_notifications,
            "push_notifications": settings.push_notifications,
            "booking_updates": settings.booking_updates,
            "offers_and_deals": settings.offers_and_deals,
            "marketing_emails": settings.marketing_emails
        }
    }

@router.put("/settings")
async def update_notification_settings(
    settings_data: dict,
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Update notification settings"""
    user_id = current_user["id"] if isinstance(current_user, dict) else current_user.id
    if db is None:
        updated = dev_store.update_notification_settings(user_id, settings_data)
        return {
            "success": True,
            "message": "Notification settings updated",
            "data": updated,
        }

    # Get or create settings
    stmt = select(NotificationSettings).where(
        NotificationSettings.user_id == user_id
    )
    result = await db.execute(stmt)
    settings = result.scalar_one_or_none()
    
    if not settings:
        settings = NotificationSettings(
            user_id=user_id,
            email_notifications=settings_data.get("email_notifications", True),
            push_notifications=settings_data.get("push_notifications", True),
            booking_updates=settings_data.get("booking_updates", True),
            offers_and_deals=settings_data.get("offers_and_deals", True),
            marketing_emails=settings_data.get("marketing_emails", False)
        )
        db.add(settings)
    else:
        if "email_notifications" in settings_data:
            settings.email_notifications = settings_data["email_notifications"]
        if "push_notifications" in settings_data:
            settings.push_notifications = settings_data["push_notifications"]
        if "booking_updates" in settings_data:
            settings.booking_updates = settings_data["booking_updates"]
        if "offers_and_deals" in settings_data:
            settings.offers_and_deals = settings_data["offers_and_deals"]
        if "marketing_emails" in settings_data:
            settings.marketing_emails = settings_data["marketing_emails"]
    
    await db.commit()
    await db.refresh(settings)
    
    return {
        "success": True,
        "message": "Notification settings updated",
        "data": {
            "email_notifications": settings.email_notifications,
            "push_notifications": settings.push_notifications,
            "booking_updates": settings.booking_updates,
            "offers_and_deals": settings.offers_and_deals,
            "marketing_emails": settings.marketing_emails
        }
    }

@router.post("/fcm-token")
async def update_fcm_token(
    fcm_data: dict,
    current_user: User = Depends(get_current_user),
    db: AsyncSession | None = Depends(get_db_session_optional)
):
    """Update FCM token for push notifications"""
    fcm_token = fcm_data.get("fcm_token")
    if not fcm_token:
        raise HTTPException(
            status_code=400,
            detail="FCM token is required"
        )
    
    # Update user's FCM token
    if isinstance(current_user, dict):
        dev_store.update_fcm_token(current_user["id"], fcm_token)
    else:
        current_user.fcm_token = fcm_token
        current_user.updated_at = datetime.now(timezone.utc)
        if db is not None:
            await db.commit()
    
    return {"success": True, "message": "FCM token updated"}
