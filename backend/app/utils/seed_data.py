"""
Seed data for the application
"""
import uuid
from datetime import datetime, timedelta

# Sample Users
SAMPLE_USERS = [
    {
        "id": str(uuid.uuid4()),
        "name": "John Doe",
        "email": "john@example.com",
        "phone": "+91 9876543210",
        "password_hash": "$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJkqvZqKm",  # password: 123456
        "role": "user",
        "avatar_url": "https://i.pravatar.cc/150?img=1",
        "is_active": True,
        "is_verified": True,
        "created_at": datetime.now()
    },
    {
        "id": str(uuid.uuid4()),
        "name": "Jane Smith",
        "email": "jane@example.com",
        "phone": "+91 9876543211",
        "password_hash": "$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJkqvZqKm",
        "role": "owner",
        "avatar_url": "https://i.pravatar.cc/150?img=5",
        "is_active": True,
        "is_verified": True,
        "created_at": datetime.now()
    }
]

# Sample Services
SAMPLE_SERVICES = [
    # Hotels
    {
        "id": str(uuid.uuid4()),
        "type": "hotel",
        "name": "Grand Plaza Hotel",
        "description": "Luxury 5-star hotel in the heart of the city with world-class amenities",
        "latitude": 28.6139,
        "longitude": 77.2090,
        "address": "Connaught Place, New Delhi",
        "city": "Delhi",
        "state": "Delhi",
        "country": "India",
        "pincode": "110001",
        "phone": "+91 11 4567 8900",
        "email": "info@grandplaza.com",
        "website": "https://grandplaza.com",
        "price_range": "₹5000-₹15000",
        "avg_rating": 4.5,
        "total_reviews": 234,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "amenities": ["WiFi", "Pool", "Gym", "Spa", "Restaurant", "Bar"],
            "photos": [
                "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800",
                "https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?w=800"
            ]
        }
    },
    {
        "id": str(uuid.uuid4()),
        "type": "hotel",
        "name": "Comfort Inn",
        "description": "Budget-friendly hotel with comfortable rooms and basic amenities",
        "latitude": 28.7041,
        "longitude": 77.1025,
        "address": "Rohini, New Delhi",
        "city": "Delhi",
        "state": "Delhi",
        "country": "India",
        "pincode": "110085",
        "phone": "+91 11 2345 6789",
        "email": "info@comfortinn.com",
        "price_range": "₹2000-₹5000",
        "avg_rating": 4.0,
        "total_reviews": 156,
        "is_active": True,
        "is_featured": False,
        "extra_data": {
            "amenities": ["WiFi", "AC", "TV", "Parking"],
            "photos": [
                "https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=800"
            ]
        }
    },
    # Coaching Centers
    {
        "id": str(uuid.uuid4()),
        "type": "coaching",
        "name": "IIT Academy",
        "description": "Premier coaching institute for IIT-JEE preparation with experienced faculty",
        "latitude": 28.6304,
        "longitude": 77.2177,
        "address": "Karol Bagh, New Delhi",
        "city": "Delhi",
        "state": "Delhi",
        "country": "India",
        "pincode": "110005",
        "phone": "+91 11 4321 0987",
        "email": "info@iitacademy.com",
        "website": "https://iitacademy.com",
        "price_range": "₹50000-₹150000",
        "avg_rating": 4.7,
        "total_reviews": 567,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "courses": ["IIT-JEE", "NEET", "Foundation"],
            "photos": [
                "https://images.unsplash.com/photo-1503676260728-1c00da094a0b?w=800"
            ]
        }
    },
    {
        "id": str(uuid.uuid4()),
        "type": "coaching",
        "name": "Success Academy",
        "description": "Comprehensive coaching for competitive exams with proven track record",
        "latitude": 28.5355,
        "longitude": 77.3910,
        "address": "Noida Sector 18",
        "city": "Noida",
        "state": "Uttar Pradesh",
        "country": "India",
        "pincode": "201301",
        "phone": "+91 120 4567 890",
        "email": "info@successacademy.com",
        "price_range": "₹30000-₹100000",
        "avg_rating": 4.4,
        "total_reviews": 342,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "courses": ["SSC", "Banking", "Railway"],
            "photos": [
                "https://images.unsplash.com/photo-1524178232363-1fb2b075b655?w=800"
            ]
        }
    },
    # PG/Hostels
    {
        "id": str(uuid.uuid4()),
        "type": "pg",
        "name": "Student's Paradise PG",
        "description": "Comfortable PG accommodation for students with all modern facilities",
        "latitude": 28.6692,
        "longitude": 77.4538,
        "address": "Indirapuram, Ghaziabad",
        "city": "Ghaziabad",
        "state": "Uttar Pradesh",
        "country": "India",
        "pincode": "201014",
        "phone": "+91 9876 543 210",
        "email": "info@studentsparadise.com",
        "price_range": "₹6000-₹12000",
        "avg_rating": 4.2,
        "total_reviews": 89,
        "is_active": True,
        "is_featured": False,
        "extra_data": {
            "amenities": ["WiFi", "AC", "Meals", "Laundry", "Security"],
            "photos": [
                "https://images.unsplash.com/photo-1555854877-bab0e564b8d5?w=800"
            ]
        }
    },
    # Doctors
    {
        "id": str(uuid.uuid4()),
        "type": "doctor",
        "name": "Dr. Rajesh Kumar",
        "description": "MBBS, MD - General Physician with 15 years of experience",
        "latitude": 28.6139,
        "longitude": 77.2090,
        "address": "Apollo Clinic, Connaught Place",
        "city": "Delhi",
        "state": "Delhi",
        "country": "India",
        "pincode": "110001",
        "phone": "+91 11 2345 6789",
        "email": "dr.rajesh@apollo.com",
        "price_range": "₹500-₹1000",
        "avg_rating": 4.8,
        "total_reviews": 456,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "specialization": "General Physician",
            "experience_years": 15,
            "consultation_fee": 500,
            "photos": [
                "https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=800"
            ]
        }
    },
    {
        "id": str(uuid.uuid4()),
        "type": "doctor",
        "name": "Dr. Priya Sharma",
        "description": "MBBS, MS - Dermatologist specializing in skin and hair treatments",
        "latitude": 28.5355,
        "longitude": 77.3910,
        "address": "Max Hospital, Noida",
        "city": "Noida",
        "state": "Uttar Pradesh",
        "country": "India",
        "pincode": "201301",
        "phone": "+91 120 4567 890",
        "email": "dr.priya@maxhospital.com",
        "price_range": "₹800-₹1500",
        "avg_rating": 4.6,
        "total_reviews": 234,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "specialization": "Dermatologist",
            "experience_years": 10,
            "consultation_fee": 800,
            "photos": [
                "https://images.unsplash.com/photo-1559839734-2b71ea197ec2?w=800"
            ]
        }
    },
    # Libraries
    {
        "id": str(uuid.uuid4()),
        "type": "library",
        "name": "Knowledge Hub Library",
        "description": "24/7 library with AC, WiFi, and extensive study material collection",
        "latitude": 28.6304,
        "longitude": 77.2177,
        "address": "Karol Bagh, New Delhi",
        "city": "Delhi",
        "state": "Delhi",
        "country": "India",
        "pincode": "110005",
        "phone": "+91 11 4321 0987",
        "email": "info@knowledgehub.com",
        "price_range": "₹500-₹2000",
        "avg_rating": 4.5,
        "total_reviews": 178,
        "is_active": True,
        "is_featured": True,
        "extra_data": {
            "amenities": ["WiFi", "AC", "24/7", "Study Material", "Lockers"],
            "seating_capacity": 200,
            "photos": [
                "https://images.unsplash.com/photo-1521587760476-6c12a4b040da?w=800"
            ]
        }
    }
]

# Sample Bookings
SAMPLE_BOOKINGS = [
    {
        "id": str(uuid.uuid4()),
        "booking_type": "hotel",
        "check_in": datetime.now() + timedelta(days=5),
        "check_out": datetime.now() + timedelta(days=7),
        "guests": 2,
        "total_amount": 10000.0,
        "status": "confirmed",
        "payment_status": "paid",
        "notes": "Early check-in requested"
    },
    {
        "id": str(uuid.uuid4()),
        "booking_type": "coaching",
        "check_in": datetime.now() - timedelta(days=30),
        "check_out": datetime.now() + timedelta(days=335),
        "guests": 1,
        "total_amount": 75000.0,
        "status": "confirmed",
        "payment_status": "paid",
        "notes": "Annual course enrollment"
    },
    {
        "id": str(uuid.uuid4()),
        "booking_type": "doctor",
        "check_in": datetime.now() - timedelta(days=2),
        "guests": 1,
        "total_amount": 500.0,
        "status": "completed",
        "payment_status": "paid",
        "notes": "Regular checkup"
    }
]

# Sample Offers
SAMPLE_OFFERS = [
    {
        "id": "offer1",
        "title": "50% OFF",
        "subtitle": "Premium Hotels",
        "badge": "LIMITED TIME",
        "description": "Get 50% discount on premium hotel bookings for stays in December",
        "discount_percentage": 50,
        "valid_until": "2024-12-31",
        "image_url": "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800"
    },
    {
        "id": "offer2",
        "title": "Free Mock Tests",
        "subtitle": "Top Coaching Centers",
        "badge": "NEW USERS",
        "description": "Get 5 free mock tests with any coaching enrollment",
        "discount_percentage": 0,
        "valid_until": "2024-12-31",
        "image_url": "https://images.unsplash.com/photo-1503676260728-1c00da094a0b?w=800"
    },
    {
        "id": "offer3",
        "title": "₹200 OFF",
        "subtitle": "Doctor Consultation",
        "badge": "HEALTH WEEK",
        "description": "Save ₹200 on your first doctor consultation",
        "discount_percentage": 0,
        "valid_until": "2024-12-31",
        "image_url": "https://images.unsplash.com/photo-1631217868264-e5b90bb7e133?w=800"
    }
]

# Sample Categories
SAMPLE_CATEGORIES = [
    {
        "id": "coaching",
        "name": "Coaching",
        "icon": "school",
        "color": "#4ECDC4",
        "count": 2
    },
    {
        "id": "hotels",
        "name": "Hotels",
        "icon": "hotel",
        "color": "#FF6B6B",
        "count": 2
    },
    {
        "id": "pg",
        "name": "PG/Hostel",
        "icon": "home",
        "color": "#95E1D3",
        "count": 1
    },
    {
        "id": "library",
        "name": "Library",
        "icon": "local_library",
        "color": "#F38181",
        "count": 1
    },
    {
        "id": "doctors",
        "name": "Doctors",
        "icon": "medical_services",
        "color": "#AA96DA",
        "count": 2
    },
    {
        "id": "deals",
        "name": "Deals",
        "icon": "local_offer",
        "color": "#FCBAD3",
        "count": 0
    }
]
