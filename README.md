# Offer Booking Platform

A comprehensive multi-service booking platform built with Flutter and FastAPI.

## Features

- Multi-service booking (Hotels, PG, Coaching, Doctors, Libraries, Deals)
- User authentication and authorization
- Real-time booking management
- Search and filter services
- Location-based service discovery
- Reviews and ratings
- Payment integration ready

## Tech Stack

### Frontend (Flutter)
- Flutter 3.0+
- Riverpod for state management
- Go Router for navigation
- Dio for HTTP requests
- Flutter Secure Storage for token management

### Backend (Python FastAPI)
- FastAPI framework
- SQLAlchemy ORM with async support
- MySQL database
- JWT authentication
- Alembic for migrations

## Setup Instructions

### Backend Setup

1. Navigate to backend directory:
```bash
cd backend
```

2. Create virtual environment:
```bash
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

3. Install dependencies:
```bash
pip install -r requirements.txt
```

4. Configure environment variables in `.env`:
```
DATABASE_URL=mysql+aiomysql://user:password@localhost/offer_booking
SECRET_KEY=your-secret-key-here
```

5. Run database migrations:
```bash
alembic upgrade head
```

6. Start the server:
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Frontend Setup

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. Update API base URL in `lib/core/network/api_client.dart` if needed

3. Run the app:
```bash
flutter run
```

## Project Structure

```
├── backend/
│   ├── app/
│   │   ├── api/          # API endpoints
│   │   ├── core/         # Core configurations
│   │   ├── models/       # Database models
│   │   ├── schemas/      # Pydantic schemas
│   │   └── services/     # Business logic
│   └── alembic/          # Database migrations
│
├── lib/
│   ├── core/             # Core utilities
│   ├── data/             # Data layer
│   ├── presentation/     # UI screens
│   └── providers/        # State management
```

## API Endpoints

- `POST /api/v1/auth/register` - User registration
- `POST /api/v1/auth/login` - User login
- `GET /api/v1/auth/me` - Get current user
- `GET /api/v1/services` - List services
- `POST /api/v1/bookings` - Create booking
- `GET /api/v1/bookings/my-bookings` - Get user bookings

## Recent Fixes

✅ Fixed authentication token handling in backend
✅ Added proper input validation
✅ Implemented API client with interceptors
✅ Created missing detail screens (PG, Library, Deal)
✅ Added booking widgets
✅ Fixed metadata/extra_data bug in service creation
✅ Added database migrations
✅ Implemented proper error handling
✅ Added loading and empty states

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License
