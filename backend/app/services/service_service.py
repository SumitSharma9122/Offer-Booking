from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_, and_
from typing import Optional, List
from datetime import datetime, timezone
import uuid
import math

from app.core import dev_store
from app.models.service import Service, Hotel, Room, CoachingInstitute, Doctor, Review
from app.models.notification import Notification
from app.models.user import User
from app.schemas.service import ServiceCreate, ServiceUpdate, ServiceFilter, RoomCreate


class ServiceService:
    def __init__(self, db: AsyncSession | None):
        self.db = db
    
    async def get_services(
        self, 
        filters: ServiceFilter, 
        skip: int = 0, 
        limit: int = 20,
        sort_by: str = "created_at"
    ) -> List[Service]:
        if self.db is None:
            return dev_store.get_services(
                filters=filters,
                skip=skip,
                limit=limit,
                sort_by=sort_by,
            )

        query = select(Service).where(Service.is_active == True)
        
        if filters.service_type:
            query = query.where(Service.type == filters.service_type)
        
        if filters.city:
            query = query.where(Service.city.ilike(f"%{filters.city}%"))
        
        if filters.rating:
            query = query.where(Service.avg_rating >= filters.rating)
        
        query = query.offset(skip).limit(limit)
        result = await self.db.execute(query)
        return result.scalars().all()
    
    async def get_service_by_id(self, service_id: str) -> Optional[Service]:
        if self.db is None:
            return dev_store.get_service_by_id(service_id)

        result = await self.db.execute(
            select(Service).where(Service.id == service_id)
        )
        return result.scalar_one_or_none()
    
    async def search_services(self, query: str) -> List[Service]:
        if self.db is None:
            return dev_store.search_services(query)

        result = await self.db.execute(
            select(Service).where(
                and_(
                    Service.is_active == True,
                    or_(
                        Service.name.ilike(f"%{query}%"),
                        Service.description.ilike(f"%{query}%"),
                        Service.city.ilike(f"%{query}%")
                    )
                )
            ).limit(50)
        )
        return result.scalars().all()
    
    async def get_nearby_services(
        self, 
        lat: float, 
        lng: float, 
        radius: float = 10,
        service_type: Optional[str] = None
    ) -> List[Service]:
        if self.db is None:
            return dev_store.get_nearby_services(
                lat,
                lng,
                radius,
                service_type,
            )

        # Simple distance calculation (for production, use PostGIS or MySQL spatial functions)
        query = select(Service).where(Service.is_active == True)
        
        if service_type:
            query = query.where(Service.type == service_type)
        
        result = await self.db.execute(query.limit(100))
        services = result.scalars().all()
        
        # Filter by distance
        nearby = []
        for service in services:
            distance = self._calculate_distance(lat, lng, service.latitude, service.longitude)
            if distance <= radius:
                nearby.append(service)
        
        return nearby
    
    def _calculate_distance(self, lat1: float, lon1: float, lat2: float, lon2: float) -> float:
        """Calculate distance in km using Haversine formula."""
        R = 6371  # Earth's radius in km
        
        dlat = math.radians(lat2 - lat1)
        dlon = math.radians(lon2 - lon1)
        
        a = (math.sin(dlat / 2) * math.sin(dlat / 2) +
             math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) *
             math.sin(dlon / 2) * math.sin(dlon / 2))
        
        c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
        return R * c
    
    async def get_featured_services(self, limit: int = 10) -> List[Service]:
        if self.db is None:
            return dev_store.get_featured_services(limit)

        result = await self.db.execute(
            select(Service).where(
                and_(Service.is_active == True, Service.is_featured == True)
            ).limit(limit)
        )
        return result.scalars().all()
    
    async def get_trending_services(
        self,
        limit: int = 10,
        service_type: Optional[str] = None,
    ) -> List[Service]:
        if self.db is None:
            return dev_store.get_trending_services(limit, service_type)

        query = select(Service).where(Service.is_active == True)
        if service_type:
            query = query.where(Service.type == service_type)
        result = await self.db.execute(
            query.order_by(Service.avg_rating.desc()).limit(limit)
        )
        return result.scalars().all()
    
    async def create_service(self, service_data: ServiceCreate, owner_id: str) -> Service:
        if self.db is None:
            return dev_store.create_service(service_data, owner_id)

        photos = service_data.photos or (service_data.extra_data or {}).get("photos") or []
        service = Service(
            id=str(uuid.uuid4()),
            type=service_data.type,
            name=service_data.name,
            description=service_data.description,
            latitude=service_data.latitude,
            longitude=service_data.longitude,
            address=service_data.address,
            city=service_data.city,
            state=service_data.state,
            country=service_data.country,
            pincode=service_data.pincode,
            phone=service_data.phone,
            email=service_data.email,
            website=service_data.website,
            owner_id=owner_id,
            photos=photos,
            price_range=service_data.price_range,
            extra_data=service_data.extra_data or {}
        )
        self.db.add(service)

        self.db.add(
            Notification(
                id=str(uuid.uuid4()),
                user_id=owner_id,
                title="Listing published",
                body=f"{service_data.name} post ho gaya. Bell icon me status dekh sakte ho.",
                notification_type="general",
                data={
                    "service_id": service.id,
                    "service_type": service.type,
                    "image_url": photos[0] if photos else None,
                },
            )
        )

        await self.db.commit()
        await self.db.refresh(service)
        return service
    
    async def update_service(self, service_id: str, service_data: ServiceUpdate) -> Optional[Service]:
        if self.db is None:
            return dev_store.update_service(service_id, service_data)

        service = await self.get_service_by_id(service_id)
        if not service:
            return None
        
        update_data = service_data.model_dump(exclude_unset=True)
        for key, value in update_data.items():
            setattr(service, key, value)
        
        service.updated_at = datetime.now(timezone.utc)
        await self.db.commit()
        await self.db.refresh(service)
        return service

    async def approve_service(self, service_id: str) -> Optional[Service]:
        if self.db is None:
            return dev_store.approve_service(service_id)

        service = await self.get_service_by_id(service_id)
        if not service:
            return None

        service.status = "approved"
        service.is_active = True
        service.verified_at = datetime.now(timezone.utc)
        service.updated_at = datetime.now(timezone.utc)
        await self.db.commit()
        await self.db.refresh(service)
        return service

    async def reject_service(self, service_id: str) -> Optional[Service]:
        if self.db is None:
            return dev_store.reject_service(service_id)

        service = await self.get_service_by_id(service_id)
        if not service:
            return None

        service.status = "rejected"
        service.is_active = False
        service.updated_at = datetime.now(timezone.utc)
        await self.db.commit()
        await self.db.refresh(service)
        return service
    
    async def delete_service(self, service_id: str) -> bool:
        if self.db is None:
            return dev_store.delete_service(service_id)

        service = await self.get_service_by_id(service_id)
        if not service:
            return False
        
        service.is_active = False
        await self.db.commit()
        return True
    
    async def add_review(
        self, 
        service_id: str, 
        user_id: str, 
        rating: int, 
        comment: str
    ) -> Review:
        if self.db is None:
            return dev_store.add_review(service_id, user_id, rating, comment)

        review = Review(
            id=str(uuid.uuid4()),
            service_id=service_id,
            user_id=user_id,
            rating=rating,
            comment=comment
        )
        
        self.db.add(review)
        
        # Update service rating
        service = await self.get_service_by_id(service_id)
        if service:
            total = service.total_reviews + 1
            new_avg = ((service.avg_rating * service.total_reviews) + rating) / total
            service.avg_rating = round(new_avg, 2)
            service.total_reviews = total
        
        await self.db.commit()
        await self.db.refresh(review)
        return review
    
    async def get_hotel_rooms(self, hotel_id: str) -> List[Room]:
        if self.db is None:
            service = dev_store.get_service_by_id(hotel_id)
            rooms = (service or {}).get("extra_data", {}).get("rooms", [])
            return rooms

        result = await self.db.execute(
            select(Room).where(Room.hotel_id == hotel_id)
        )
        return result.scalars().all()
    
    async def add_room(self, hotel_id: str, room_data: RoomCreate) -> Room:
        if self.db is None:
            return dev_store.add_room(
                hotel_id,
                {
                    "room_type": room_data.room_type,
                    "description": room_data.description,
                    "price_per_night": room_data.price_per_night,
                    "max_guests": room_data.max_guests,
                    "total_rooms": room_data.total_rooms,
                    "amenities": room_data.amenities,
                },
            )

        room = Room(
            id=str(uuid.uuid4()),
            hotel_id=hotel_id,
            room_type=room_data.room_type,
            description=room_data.description,
            price_per_night=room_data.price_per_night,
            max_guests=room_data.max_guests,
            total_rooms=room_data.total_rooms,
            available_rooms=room_data.total_rooms,
            amenities=room_data.amenities
        )
        
        self.db.add(room)
        await self.db.commit()
        await self.db.refresh(room)
        return room
