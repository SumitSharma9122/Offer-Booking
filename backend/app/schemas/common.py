from pydantic import BaseModel
from typing import Optional


class DashboardStats(BaseModel):
    total_services: int
    total_bookings: int
    active_users: int
    total_revenue: float
    hotels: Optional[int] = 0
    coaching: Optional[int] = 0
    doctors: Optional[int] = 0
    pg: Optional[int] = 0
    libraries: Optional[int] = 0


class MessageResponse(BaseModel):
    message: str
    success: bool = True


class ErrorResponse(BaseModel):
    error: str
    detail: Optional[str] = None
    success: bool = False
