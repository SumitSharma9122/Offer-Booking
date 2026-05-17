# 🚀 Backend Setup Guide - Complete Real Database Integration

## ✅ Step-by-Step Setup

### 1. Install MySQL (If not installed)

**Windows:**
- Download MySQL from: https://dev.mysql.com/downloads/installer/
- Install MySQL Server
- Remember your root password

**Mac:**
```bash
brew install mysql
brew services start mysql
```

**Linux:**
```bash
sudo apt-get install mysql-server
sudo systemctl start mysql
```

### 2. Create Database

```bash
# Login to MySQL
mysql -u root -p

# Create database
CREATE DATABASE nearby_app_db;

# Create user (optional)
CREATE USER 'appuser'@'localhost' IDENTIFIED BY 'apppassword';
GRANT ALL PRIVILEGES ON nearby_app_db.* TO 'appuser'@'localhost';
FLUSH PRIVILEGES;

# Exit
EXIT;
```

### 3. Configure Environment

Create `.env` file in `backend/` folder:

```env
# Database
DATABASE_URL=mysql+aiomysql://root:YOUR_PASSWORD@localhost:3306/nearby_app_db

# Security
SECRET_KEY=your_super_secret_key_change_this_in_production_12345
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30
REFRESH_TOKEN_EXPIRE_DAYS=7

# App
APP_NAME=Offer Booking API
APP_VERSION=1.0.0
DEBUG=True

# CORS
ALLOWED_ORIGINS=["http://localhost:3000","http://localhost:8080","http://10.0.2.2:8000"]
```

### 4. Install Python Dependencies

```bash
cd backend
pip install -r requirements.txt
```

### 5. Run Database Migrations

```bash
# Create tables
alembic upgrade head
```

### 6. Seed Database with Sample Data

```bash
# Run seed script
python seed_database.py
```

This will create:
- ✅ 3 Users (john@example.com, jane@example.com, admin@example.com)
- ✅ 8 Services (Hotels, Coaching, Doctors, PG, Library)
- ✅ 3 Sample Bookings

### 7. Start Backend Server

```bash
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### 8. Verify Setup

Visit: http://localhost:8000/docs

You should see Swagger UI with all endpoints.

## 🧪 Test Login

### Test Credentials:
```
Email: john@example.com
Password: 123456

Email: jane@example.com (Owner)
Password: 123456

Email: admin@example.com (Admin)
Password: admin123
```

### Test API:

```bash
# Register new user
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "full_name": "Test User",
    "email": "test@test.com",
    "password": "123456",
    "phone_number": "+919876543210"
  }'

# Login
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=john@example.com&password=123456"

# Get services
curl http://localhost:8000/api/v1/services

# Get dashboard data
curl http://localhost:8000/api/v1/dashboard/offers
curl http://localhost:8000/api/v1/dashboard/categories
curl http://localhost:8000/api/v1/dashboard/trending
```

## 📊 Database Schema

### Users Table
- id (UUID)
- name
- email (unique)
- phone
- password_hash
- role (user/owner/admin)
- avatar_url
- is_active
- is_verified
- last_login_at
- created_at
- updated_at

### Services Table
- id (UUID)
- type (hotel/coaching/doctor/pg/library)
- name
- description
- latitude, longitude
- address, city, state, country, pincode
- phone, email, website
- owner_id (FK to users)
- price_range
- avg_rating
- total_reviews
- is_active
- is_featured
- extra_data (JSON)
- created_at
- updated_at

### Bookings Table
- id (UUID)
- user_id (FK to users)
- service_id (FK to services)
- booking_type
- check_in, check_out
- guests
- total_amount
- status (pending/confirmed/completed/cancelled)
- payment_status
- payment_id
- notes
- created_at
- updated_at

## 🔧 Troubleshooting

### Issue: Can't connect to MySQL
**Solution:**
```bash
# Check if MySQL is running
sudo systemctl status mysql  # Linux
brew services list  # Mac

# Start MySQL
sudo systemctl start mysql  # Linux
brew services start mysql  # Mac
```

### Issue: Access denied for user
**Solution:**
- Check your password in `.env` file
- Make sure user has permissions
- Try with root user first

### Issue: Database doesn't exist
**Solution:**
```bash
mysql -u root -p
CREATE DATABASE nearby_app_db;
```

### Issue: Alembic migration fails
**Solution:**
```bash
# Drop all tables and recreate
alembic downgrade base
alembic upgrade head
```

### Issue: Seed script fails
**Solution:**
- Make sure tables are created first (run alembic upgrade head)
- Check database connection in `.env`
- Run: `python seed_database.py`

## 📱 Flutter App Configuration

Update `lib/core/network/api_client.dart`:

```dart
class ApiClient {
  // For localhost (iOS Simulator)
  static const String baseUrl = 'http://localhost:8000/api/v1';
  
  // For Android Emulator
  // static const String baseUrl = 'http://10.0.2.2:8000/api/v1';
  
  // For Real Device (use your computer's IP)
  // static const String baseUrl = 'http://192.168.1.100:8000/api/v1';
}
```

## ✅ Verification Checklist

- [ ] MySQL installed and running
- [ ] Database created
- [ ] `.env` file configured
- [ ] Dependencies installed
- [ ] Migrations run successfully
- [ ] Database seeded with sample data
- [ ] Backend server running
- [ ] Can access Swagger UI at /docs
- [ ] Can login with test credentials
- [ ] Flutter app can connect to backend

## 🎉 Success!

If all steps completed successfully:
1. Backend is running on http://localhost:8000
2. Database has sample data
3. You can login with john@example.com / 123456
4. All APIs are working
5. Flutter app can connect and fetch data

## 📚 Next Steps

1. Start Flutter app: `flutter run`
2. Login with test credentials
3. Browse services
4. Create bookings
5. Test all features

**Everything is now working with real database!** 🚀
