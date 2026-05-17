"""
Script to seed the database with sample data
Run this after creating tables: python seed_database.py
"""
import asyncio
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from passlib.context import CryptContext
import uuid
from datetime import datetime, timedelta

from app.core.config import get_settings
from app.models.user import User
from app.models.service import Service
from app.models.booking import Booking

settings = get_settings()
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# Create async engine
engine = create_async_engine(settings.database_url, echo=True)
async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)


async def seed_users():
    """Seed sample users"""
    async with async_session() as session:
        # Check if users already exist
        from sqlalchemy import select
        result = await session.execute(select(User))
        if result.scalars().first():
            print("Users already exist, skipping...")
            return
        
        users = [
            User(
                id=str(uuid.uuid4()),
                name="John Doe",
                email="john@example.com",
                phone="+919876543210",
                password_hash=pwd_context.hash("123456"),
                role="user",
                avatar_url="https://i.pravatar.cc/150?img=1",
                is_active=True,
                is_verified=True,
                created_at=datetime.now()
            ),
            User(
                id=str(uuid.uuid4()),
                name="Jane Smith",
                email="jane@example.com",
                phone="+919876543211",
                password_hash=pwd_context.hash("123456"),
                role="owner",
                avatar_url="https://i.pravatar.cc/150?img=5",
                is_active=True,
                is_verified=True,
                created_at=datetime.now()
            ),
            User(
                id=str(uuid.uuid4()),
                name="Admin User",
                email="admin@example.com",
                phone="+919876543212",
                password_hash=pwd_context.hash("admin123"),
                role="admin",
                avatar_url="https://i.pravatar.cc/150?img=10",
                is_active=True,
                is_verified=True,
                created_at=datetime.now()
            )
        ]
        
        session.add_all(users)
        await session.commit()
        print(f"✅ Created {len(users)} users")
        return users


async def seed_services(owner_id):
    """Seed sample services"""
    async with async_session() as session:
        # Check if services already exist
        from sqlalchemy import select
        result = await session.execute(select(Service))
        if result.scalars().first():
            print("Services already exist, skipping...")
            return
        
        services = [
            # Hotels
            Service(
                id=str(uuid.uuid4()),
                type="hotel",
                name="Grand Plaza Hotel",
                description="Luxury 5-star hotel in the heart of the city with world-class amenities",
                latitude=28.6139,
                longitude=77.2090,
                address="Connaught Place, New Delhi",
                city="Delhi",
                state="Delhi",
                country="India",
                pincode="110001",
                phone="+91 11 4567 8900",
                email="info@grandplaza.com",
                website="https://grandplaza.com",
                owner_id=owner_id,
                price_range="₹5000-₹15000",
                avg_rating=4.5,
                total_reviews=234,
                is_active=True,
                is_featured=True,
                extra_data={
                    "amenities": ["WiFi", "Pool", "Gym", "Spa", "Restaurant", "Bar"],
                    "photos": [
                        "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800",
                        "https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?w=800"
                    ]
                }
            ),
            Service(
                id=str(uuid.uuid4()),
                type="hotel",
                name="Comfort Inn",
                description="Budget-friendly hotel with comfortable rooms and basic amenities",
                latitude=28.7041,
                longitude=77.1025,
                address="Rohini, New Delhi",
                city="Delhi",
                state="Delhi",
                country="India",
                pincode="110085",
                phone="+91 11 2345 6789",
                email="info@comfortinn.com",
                owner_id=owner_id,
                price_range="₹2000-₹5000",
                avg_rating=4.0,
                total_reviews=156,
                is_active=True,
                is_featured=False,
                extra_data={
                    "amenities": ["WiFi", "AC", "TV", "Parking"],
                    "photos": ["https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=800"]
                }
            ),
            # Coaching Centers
            Service(
                id=str(uuid.uuid4()),
                type="coaching",
                name="IIT Academy",
                description="Premier coaching institute for IIT-JEE preparation with experienced faculty",
                latitude=28.6304,
                longitude=77.2177,
                address="Karol Bagh, New Delhi",
                city="Delhi",
                state="Delhi",
                country="India",
                pincode="110005",
                phone="+91 11 4321 0987",
                email="info@iitacademy.com",
                website="https://iitacademy.com",
                owner_id=owner_id,
                price_range="₹50000-₹150000",
                avg_rating=4.7,
                total_reviews=567,
                is_active=True,
                is_featured=True,
                extra_data={
                    "courses": ["IIT-JEE", "NEET", "Foundation"],
                    "photos": ["https://images.unsplash.com/photo-1503676260728-1c00da094a0b?w=800"]
                }
            ),
            Service(
                id=str(uuid.uuid4()),
                type="coaching",
                name="Success Academy",
                description="Comprehensive coaching for competitive exams with proven track record",
                latitude=28.5355,
                longitude=77.3910,
                address="Noida Sector 18",
                city="Noida",
                state="Uttar Pradesh",
                country="India",
                pincode="201301",
                phone="+91 120 4567 890",
                email="info@successacademy.com",
                owner_id=owner_id,
                price_range="₹30000-₹100000",
                avg_rating=4.4,
                total_reviews=342,
                is_active=True,
                is_featured=True,
                extra_data={
                    "courses": ["SSC", "Banking", "Railway"],
                    "photos": ["https://images.unsplash.com/photo-1524178232363-1fb2b075b655?w=800"]
                }
            ),
            # PG/Hostels
            Service(
                id=str(uuid.uuid4()),
                type="pg",
                name="Student's Paradise PG",
                description="Comfortable PG accommodation for students with all modern facilities",
                latitude=28.6692,
                longitude=77.4538,
                address="Indirapuram, Ghaziabad",
                city="Ghaziabad",
                state="Uttar Pradesh",
                country="India",
                pincode="201014",
                phone="+91 9876 543 210",
                email="info@studentsparadise.com",
                owner_id=owner_id,
                price_range="₹6000-₹12000",
                avg_rating=4.2,
                total_reviews=89,
                is_active=True,
                is_featured=False,
                extra_data={
                    "amenities": ["WiFi", "AC", "Meals", "Laundry", "Security"],
                    "photos": ["https://images.unsplash.com/photo-1555854877-bab0e564b8d5?w=800"]
                }
            ),
            # Doctors
            Service(
                id=str(uuid.uuid4()),
                type="doctor",
                name="Dr. Rajesh Kumar",
                description="MBBS, MD - General Physician with 15 years of experience",
                latitude=28.6139,
                longitude=77.2090,
                address="Apollo Clinic, Connaught Place",
                city="Delhi",
                state="Delhi",
                country="India",
                pincode="110001",
                phone="+91 11 2345 6789",
                email="dr.rajesh@apollo.com",
                owner_id=owner_id,
                price_range="₹500-₹1000",
                avg_rating=4.8,
                total_reviews=456,
                is_active=True,
                is_featured=True,
                extra_data={
                    "specialization": "General Physician",
                    "experience_years": 15,
                    "consultation_fee": 500,
                    "photos": ["https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=800"]
                }
            ),
            Service(
                id=str(uuid.uuid4()),
                type="doctor",
                name="Dr. Priya Sharma",
                description="MBBS, MS - Dermatologist specializing in skin and hair treatments",
                latitude=28.5355,
                longitude=77.3910,
                address="Max Hospital, Noida",
                city="Noida",
                state="Uttar Pradesh",
                country="India",
                pincode="201301",
                phone="+91 120 4567 890",
                email="dr.priya@maxhospital.com",
                owner_id=owner_id,
                price_range="₹800-₹1500",
                avg_rating=4.6,
                total_reviews=234,
                is_active=True,
                is_featured=True,
                extra_data={
                    "specialization": "Dermatologist",
                    "experience_years": 10,
                    "consultation_fee": 800,
                    "photos": ["https://images.unsplash.com/photo-1559839734-2b71ea197ec2?w=800"]
                }
            ),
            # Libraries
            Service(
                id=str(uuid.uuid4()),
                type="library",
                name="Knowledge Hub Library",
                description="24/7 library with AC, WiFi, and extensive study material collection",
                latitude=28.6304,
                longitude=77.2177,
                address="Karol Bagh, New Delhi",
                city="Delhi",
                state="Delhi",
                country="India",
                pincode="110005",
                phone="+91 11 4321 0987",
                email="info@knowledgehub.com",
                owner_id=owner_id,
                price_range="₹500-₹2000",
                avg_rating=4.5,
                total_reviews=178,
                is_active=True,
                is_featured=True,
                extra_data={
                    "amenities": ["WiFi", "AC", "24/7", "Study Material", "Lockers"],
                    "seating_capacity": 200,
                    "photos": ["https://images.unsplash.com/photo-1521587760476-6c12a4b040da?w=800"]
                }
            )
        ]
        
        session.add_all(services)
        await session.commit()
        print(f"✅ Created {len(services)} services")
        return services


async def seed_bookings(user_id, service_ids):
    """Seed sample bookings"""
    async with async_session() as session:
        # Check if bookings already exist
        from sqlalchemy import select
        result = await session.execute(select(Booking))
        if result.scalars().first():
            print("Bookings already exist, skipping...")
            return
        
        bookings = [
            Booking(
                id=str(uuid.uuid4()),
                user_id=user_id,
                service_id=service_ids[0],  # Hotel
                booking_type="hotel",
                check_in=datetime.now() + timedelta(days=5),
                check_out=datetime.now() + timedelta(days=7),
                guests=2,
                total_amount=10000.0,
                status="confirmed",
                payment_status="paid",
                notes="Early check-in requested"
            ),
            Booking(
                id=str(uuid.uuid4()),
                user_id=user_id,
                service_id=service_ids[2],  # Coaching
                booking_type="coaching",
                check_in=datetime.now() - timedelta(days=30),
                check_out=datetime.now() + timedelta(days=335),
                guests=1,
                total_amount=75000.0,
                status="confirmed",
                payment_status="paid",
                notes="Annual course enrollment"
            ),
            Booking(
                id=str(uuid.uuid4()),
                user_id=user_id,
                service_id=service_ids[5],  # Doctor
                booking_type="doctor",
                check_in=datetime.now() - timedelta(days=2),
                guests=1,
                total_amount=500.0,
                status="completed",
                payment_status="paid",
                notes="Regular checkup"
            )
        ]
        
        session.add_all(bookings)
        await session.commit()
        print(f"✅ Created {len(bookings)} bookings")


async def main():
    """Main seeding function"""
    print("🌱 Starting database seeding...")
    
    try:
        # Seed users
        users = await seed_users()
        if not users:
            # Get existing users
            async with async_session() as session:
                from sqlalchemy import select
                result = await session.execute(select(User))
                users = result.scalars().all()
        
        # Seed services
        owner_id = users[1].id if len(users) > 1 else users[0].id
        services = await seed_services(owner_id)
        if not services:
            # Get existing services
            async with async_session() as session:
                from sqlalchemy import select
                result = await session.execute(select(Service))
                services = result.scalars().all()
        
        # Seed bookings
        user_id = users[0].id
        service_ids = [s.id for s in services]
        await seed_bookings(user_id, service_ids)
        
        print("\n✅ Database seeding completed successfully!")
        print(f"   - Users: {len(users)}")
        print(f"   - Services: {len(services)}")
        print(f"   - Bookings: 3")
        print("\n📝 Test Credentials:")
        print("   Email: john@example.com")
        print("   Password: 123456")
        
    except Exception as e:
        print(f"\n❌ Error seeding database: {e}")
        import traceback
        traceback.print_exc()
    finally:
        await engine.dispose()


if __name__ == "__main__":
    asyncio.run(main())
