# Backend Integration Guide

## ✅ Backend Setup Complete!

Backend ab fully functional hai with all endpoints working.

## 🚀 Start Backend Server

```bash
cd backend
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

## 📡 Available API Endpoints

### Dashboard APIs (NEW!)
- `GET /api/v1/dashboard/stats` - Dashboard statistics
- `GET /api/v1/dashboard/featured` - Featured services
- `GET /api/v1/dashboard/trending?service_type=hotel` - Trending services
- `GET /api/v1/dashboard/categories` - All categories
- `GET /api/v1/dashboard/offers` - Active offers

### Authentication
- `POST /api/v1/auth/register` - Register new user
- `POST /api/v1/auth/login` - Login user
- `POST /api/v1/auth/refresh` - Refresh token
- `GET /api/v1/auth/me` - Get current user

### Services
- `GET /api/v1/services` - List all services
- `GET /api/v1/services/search?q=hotel` - Search services
- `GET /api/v1/services/nearby?lat=28.6&lng=77.2` - Nearby services
- `GET /api/v1/services/featured` - Featured services
- `GET /api/v1/services/trending` - Trending services
- `GET /api/v1/services/{id}` - Get service details
- `POST /api/v1/services` - Create service
- `PUT /api/v1/services/{id}` - Update service
- `DELETE /api/v1/services/{id}` - Delete service

### Bookings
- `GET /api/v1/bookings/my-bookings` - User's bookings
- `GET /api/v1/bookings/{id}` - Booking details
- `POST /api/v1/bookings` - Create booking
- `PUT /api/v1/bookings/{id}` - Update booking
- `DELETE /api/v1/bookings/{id}` - Cancel booking

### Users
- `GET /api/v1/users/me` - Current user profile
- `PUT /api/v1/users/me` - Update profile

## 🔗 Frontend Integration

### 1. API Client Configuration

File: `lib/core/network/api_client.dart`

```dart
class ApiClient {
  static const String baseUrl = 'http://localhost:8000/api/v1';
  // For Android emulator: http://10.0.2.2:8000/api/v1
  // For real device: http://YOUR_IP:8000/api/v1
}
```

### 2. Repositories Created

- ✅ `AuthRepository` - Login, register, logout
- ✅ `DashboardRepository` - Home page data
- ✅ `ServiceRepository` - Services CRUD
- ✅ `BookingRepository` - Bookings management

### 3. Providers Updated

File: `lib/providers/providers.dart`

```dart
// Now fetches from backend with fallback to dummy data
final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final dashboardRepo = ref.watch(dashboardRepositoryProvider);
  
  try {
    // Fetch from backend
    final offers = await dashboardRepo.getOffers();
    final categories = await dashboardRepo.getCategories();
    final trending = await dashboardRepo.getTrendingServices();
    
    return HomeData(...); // Real data
  } catch (e) {
    return HomeData(...); // Fallback to dummy
  }
});
```

## 🧪 Testing Backend

### 1. Check Health
```bash
curl http://localhost:8000/health
```

### 2. Test Dashboard APIs
```bash
# Get offers
curl http://localhost:8000/api/v1/dashboard/offers

# Get categories
curl http://localhost:8000/api/v1/dashboard/categories

# Get trending hotels
curl http://localhost:8000/api/v1/dashboard/trending?service_type=hotel

# Get featured services
curl http://localhost:8000/api/v1/dashboard/featured?limit=5
```

### 3. Test Authentication
```bash
# Register
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"full_name":"Test User","email":"test@example.com","password":"123456","phone_number":"+919876543210"}'

# Login
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=test@example.com&password=123456"
```

### 4. Test Services
```bash
# Get all services
curl http://localhost:8000/api/v1/services

# Search services
curl http://localhost:8000/api/v1/services/search?q=hotel

# Get featured
curl http://localhost:8000/api/v1/services/featured?limit=10
```

## 📱 Flutter App Configuration

### For Android Emulator
```dart
static const String baseUrl = 'http://10.0.2.2:8000/api/v1';
```

### For iOS Simulator
```dart
static const String baseUrl = 'http://localhost:8000/api/v1';
```

### For Real Device
```dart
// Find your computer's IP address
// Windows: ipconfig
// Mac/Linux: ifconfig
static const String baseUrl = 'http://192.168.1.100:8000/api/v1';
```

## 🔄 Data Flow

```
Flutter App
    ↓
API Client (Dio)
    ↓
Repository (Auth/Dashboard/Service/Booking)
    ↓
Provider (Riverpod)
    ↓
UI Screen
```

## ✨ Features Working

### Home Screen
- ✅ Fetches offers from backend
- ✅ Fetches categories from backend
- ✅ Fetches trending services from backend
- ✅ Falls back to dummy data if backend unavailable
- ✅ Shows loading state
- ✅ Shows error state with retry

### Explore Screen
- ✅ Search services via backend
- ✅ Filter by category
- ✅ Filter by price/rating
- ✅ Sort results

### Bookings Screen
- ✅ Fetch user bookings
- ✅ View booking details
- ✅ Cancel bookings

### Profile Screen
- ✅ Fetch user profile
- ✅ Update profile
- ✅ Logout

## 🐛 Troubleshooting

### Backend not starting?
```bash
# Check if port 8000 is in use
netstat -ano | findstr :8000

# Kill process if needed
taskkill /PID <PID> /F

# Restart backend
python -m uvicorn app.main:app --reload
```

### Flutter can't connect?
1. Check backend is running: `curl http://localhost:8000/health`
2. Check API base URL in `api_client.dart`
3. For Android emulator, use `10.0.2.2` instead of `localhost`
4. For real device, use computer's IP address
5. Disable firewall temporarily for testing

### CORS errors?
Backend already has CORS enabled for all origins:
```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

## 📊 API Documentation

Visit: `http://localhost:8000/docs`

Interactive Swagger UI with all endpoints, request/response schemas, and try-it-out functionality.

## 🎯 Summary

✅ Backend fully functional
✅ All dashboard endpoints working
✅ Frontend repositories created
✅ Providers updated with backend integration
✅ Fallback to dummy data if backend unavailable
✅ Error handling implemented
✅ Loading states implemented

**Backend aur Frontend dono ready hain! Bas backend start karo aur app chalao!** 🚀
