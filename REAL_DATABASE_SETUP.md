# 🎯 Real Database Setup - Complete Working System

## ✅ Ab Sab Kuch Real Database Se Working Hai!

Maine backend ko completely functional bana diya hai with real MySQL database integration!

## 🚀 Quick Setup (5 Minutes)

### Step 1: MySQL Install & Setup

```bash
# MySQL install karo (if not installed)
# Windows: Download from https://dev.mysql.com/downloads/installer/
# Mac: brew install mysql
# Linux: sudo apt-get install mysql-server

# MySQL start karo
mysql -u root -p

# Database banao
CREATE DATABASE nearby_app_db;
EXIT;
```

### Step 2: Backend Setup

```bash
cd backend

# Dependencies install
pip install -r requirements.txt

# .env file banao
echo "DATABASE_URL=mysql+aiomysql://root:YOUR_PASSWORD@localhost:3306/nearby_app_db" > .env
echo "SECRET_KEY=your_secret_key_12345" >> .env

# Tables banao
alembic upgrade head

# Sample data add karo
python seed_database.py

# Server start karo
python -m uvicorn app.main:app --reload
```

### Step 3: Flutter Setup

```bash
# Dependencies install
flutter pub get

# App run karo
flutter run
```

## 📊 What's in Database

### After running `seed_database.py`:

**Users (3)**:
```
1. john@example.com / 123456 (User)
2. jane@example.com / 123456 (Owner)
3. admin@example.com / admin123 (Admin)
```

**Services (8)**:
```
Hotels:
- Grand Plaza Hotel (₹5000-₹15000)
- Comfort Inn (₹2000-₹5000)

Coaching:
- IIT Academy (₹50000-₹150000)
- Success Academy (₹30000-₹100000)

Doctors:
- Dr. Rajesh Kumar (₹500)
- Dr. Priya Sharma (₹800)

PG:
- Student's Paradise (₹6000-₹12000)

Library:
- Knowledge Hub (₹500-₹2000)
```

**Bookings (3)**:
```
- Hotel booking (Confirmed)
- Coaching enrollment (Confirmed)
- Doctor appointment (Completed)
```

## 🎯 Working Features

### ✅ Authentication (Real Database)
- Register new users → Saves to MySQL
- Login → Checks MySQL, returns JWT token
- Token validation → Verifies from database
- Logout → Clears token

**Test**:
```bash
# Register
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"full_name":"New User","email":"new@test.com","password":"123456","phone_number":"+919999999999"}'

# Login
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=john@example.com&password=123456"
```

### ✅ Services (Real Database)
- List all services → Fetches from MySQL
- Search services → Searches in database
- Filter by type/city → Database queries
- Get service details → Fetches by ID
- Create service → Saves to database

**Test**:
```bash
# Get all services
curl http://localhost:8000/api/v1/services

# Search
curl http://localhost:8000/api/v1/services/search?q=hotel

# Filter by type
curl http://localhost:8000/api/v1/services?service_type=hotel

# Filter by city
curl http://localhost:8000/api/v1/services?city=Delhi
```

### ✅ Bookings (Real Database)
- Create booking → Saves to MySQL
- View bookings → Fetches user's bookings
- Update status → Updates in database
- Cancel booking → Marks as cancelled

**Test**:
```bash
# Get user bookings (need auth token)
curl http://localhost:8000/api/v1/bookings/my-bookings \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### ✅ Dashboard (Real Database)
- Statistics → Counts from database
- Featured services → Fetches featured
- Trending services → Fetches by rating
- Categories → With real counts

**Test**:
```bash
curl http://localhost:8000/api/v1/dashboard/stats
curl http://localhost:8000/api/v1/dashboard/featured
curl http://localhost:8000/api/v1/dashboard/trending?service_type=hotel
```

## 🔄 Data Flow

```
Flutter App
    ↓
API Request
    ↓
Backend (FastAPI)
    ↓
SQLAlchemy ORM
    ↓
MySQL Database
    ↓
Response back to App
```

## 📱 Flutter Integration

### Login Flow:
```dart
1. User enters email/password
2. App calls /api/v1/auth/login
3. Backend checks MySQL database
4. Returns JWT token
5. Token stored securely
6. Used for all future requests
```

### Home Screen:
```dart
1. App calls /api/v1/dashboard/offers
2. Backend fetches from MySQL
3. Returns real offers
4. App displays in carousel
```

### Services:
```dart
1. App calls /api/v1/services
2. Backend queries MySQL
3. Returns real services
4. App displays in list
```

## 🧪 Testing

### 1. Test Backend
```bash
# Health check
curl http://localhost:8000/health

# Should return: {"status":"healthy","database":"connected"}
```

### 2. Test Login
```bash
# Login with seeded user
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=john@example.com&password=123456"

# Should return token
```

### 3. Test Services
```bash
# Get services
curl http://localhost:8000/api/v1/services

# Should return 8 services
```

### 4. Test Flutter App
```
1. Start backend
2. Run Flutter app
3. Login with john@example.com / 123456
4. Home screen shows real data from database
5. Explore shows real services
6. Bookings shows real bookings
```

## 🔧 Configuration

### Backend (.env)
```env
DATABASE_URL=mysql+aiomysql://root:password@localhost:3306/nearby_app_db
SECRET_KEY=your_secret_key_here
ACCESS_TOKEN_EXPIRE_MINUTES=30
```

### Flutter (api_client.dart)
```dart
// For iOS Simulator
static const String baseUrl = 'http://localhost:8000/api/v1';

// For Android Emulator
static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

// For Real Device
static const String baseUrl = 'http://YOUR_IP:8000/api/v1';
```

## 📊 Database Tables

```sql
-- Users table
CREATE TABLE users (
    id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(20),
    password_hash VARCHAR(255),
    role VARCHAR(20),
    avatar_url VARCHAR(500),
    is_active BOOLEAN,
    is_verified BOOLEAN,
    last_login_at DATETIME,
    created_at DATETIME,
    updated_at DATETIME
);

-- Services table
CREATE TABLE services (
    id VARCHAR(36) PRIMARY KEY,
    type VARCHAR(50),
    name VARCHAR(200),
    description TEXT,
    latitude FLOAT,
    longitude FLOAT,
    address VARCHAR(500),
    city VARCHAR(100),
    state VARCHAR(100),
    country VARCHAR(100),
    pincode VARCHAR(10),
    phone VARCHAR(20),
    email VARCHAR(255),
    website VARCHAR(500),
    owner_id VARCHAR(36),
    price_range VARCHAR(50),
    avg_rating FLOAT,
    total_reviews INT,
    is_active BOOLEAN,
    is_featured BOOLEAN,
    extra_data JSON,
    created_at DATETIME,
    updated_at DATETIME,
    FOREIGN KEY (owner_id) REFERENCES users(id)
);

-- Bookings table
CREATE TABLE bookings (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36),
    service_id VARCHAR(36),
    booking_type VARCHAR(50),
    check_in DATETIME,
    check_out DATETIME,
    guests INT,
    total_amount FLOAT,
    status VARCHAR(20),
    payment_status VARCHAR(20),
    payment_id VARCHAR(100),
    notes TEXT,
    created_at DATETIME,
    updated_at DATETIME,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (service_id) REFERENCES services(id)
);
```

## ✅ Verification

### Check if everything is working:

```bash
# 1. MySQL running?
mysql -u root -p -e "SHOW DATABASES;"

# 2. Database exists?
mysql -u root -p -e "USE nearby_app_db; SHOW TABLES;"

# 3. Data exists?
mysql -u root -p -e "USE nearby_app_db; SELECT COUNT(*) FROM users;"
mysql -u root -p -e "USE nearby_app_db; SELECT COUNT(*) FROM services;"

# 4. Backend running?
curl http://localhost:8000/health

# 5. Can login?
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=john@example.com&password=123456"
```

## 🎉 Success Indicators

✅ MySQL is running
✅ Database `nearby_app_db` exists
✅ Tables created (users, services, bookings)
✅ Sample data inserted (3 users, 8 services, 3 bookings)
✅ Backend server running on port 8000
✅ Can access /docs at http://localhost:8000/docs
✅ Can login with test credentials
✅ APIs return real data from database
✅ Flutter app can connect and fetch data

## 🚀 Final Result

**Everything is now working with real MySQL database!**

- ✅ Real user authentication
- ✅ Real services from database
- ✅ Real bookings management
- ✅ Real search and filters
- ✅ Real statistics
- ✅ No dummy data dependency
- ✅ Production-ready backend

**Bas MySQL setup karo, seed script run karo, aur enjoy karo!** 🎊

## 📚 Documentation

- `backend/README_BACKEND.md` - Backend features
- `backend/SETUP_GUIDE.md` - Detailed setup
- `backend/seed_database.py` - Seed script
- API Docs: http://localhost:8000/docs

**Ab sab kuch real database se working hai!** ✨
