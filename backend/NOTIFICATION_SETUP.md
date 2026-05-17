# Notification System Setup Guide

## 1. Database Setup

Run the SQL script to add notification tables:

```bash
mysql -u your_username -p your_database < add_notification_tables.sql
```

Or manually execute the SQL in your database client.

## 2. Backend API Endpoints

The following notification endpoints are now available:

### Authentication Endpoints
- `POST /api/v1/auth/fcm-token` - Update FCM token

### Notification Endpoints
- `GET /api/v1/notifications/list` - Get user notifications
- `PUT /api/v1/notifications/mark-read` - Mark notifications as read
- `PUT /api/v1/notifications/mark-all-read` - Mark all notifications as read
- `DELETE /api/v1/notifications/{notification_id}` - Delete a notification
- `GET /api/v1/notifications/settings` - Get notification settings
- `PUT /api/v1/notifications/settings` - Update notification settings

## 3. Frontend Integration

### Dependencies Added
- `firebase_core: ^3.1.0`
- `firebase_messaging: ^15.0.1`
- `flutter_local_notifications: ^17.1.2`

### Key Files Created

#### Frontend:
1. `lib/core/network/api_endpoints.dart` - API endpoint definitions
2. `lib/core/services/push_notification_service.dart` - Push notification service
3. `lib/providers/notification_provider.dart` - Notification state management
4. `lib/providers/profile_provider.dart` - Profile state management
5. `lib/presentation/profile/profile_screen.dart` - Premium profile screen
6. `lib/presentation/profile/widgets/profile_header_card.dart` - Profile header
7. `lib/presentation/profile/widgets/profile_menu_tile.dart` - Menu tile
8. `lib/presentation/profile/notifications/notification_center_screen.dart` - Notification center
9. `lib/presentation/profile/settings/` - All settings screens

#### Backend:
1. `backend/app/api/v1/notifications.py` - Notification API routes
2. `backend/app/models/notification.py` - Notification models
3. `backend/app/schemas/notification.py` - Notification schemas

## 4. Firebase Setup

### Android Setup
1. Add `google-services.json` to `android/app/`
2. Update `android/build.gradle`:
   ```gradle
   dependencies {
       classpath 'com.google.gms:google-services:4.3.15'
   }
   ```
3. Update `android/app/build.gradle`:
   ```gradle
   apply plugin: 'com.google.gms.google-services'
   ```

### iOS Setup
1. Add `GoogleService-Info.plist` to `ios/Runner/`
2. Enable push notifications in Xcode capabilities

## 5. Testing the System

### 1. Start the backend:
```bash
cd backend
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### 2. Run the Flutter app:
```bash
flutter run
```

### 3. Test Features:
- Profile screen shows notification badge
- Notification center displays notifications
- Mark notifications as read
- Update notification settings
- Receive push notifications

## 6. Troubleshooting

### Common Issues:

1. **Notifications not showing**
   - Check Firebase setup
   - Verify FCM token is being saved
   - Check backend notification routes

2. **API connection errors**
   - Verify backend is running on `http://10.0.2.2:8000`
   - Check CORS settings in backend

3. **Database errors**
   - Run the SQL migration script
   - Check database connection

4. **Push notifications not working**
   - Check Firebase configuration
   - Verify device token registration
   - Test with Firebase Console