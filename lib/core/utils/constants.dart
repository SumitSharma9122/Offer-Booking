import 'package:flutter/foundation.dart';

class AppConstants {
  static const String appName = 'Offer Booking';
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get apiBaseUrl {
    if (_overrideBaseUrl.isNotEmpty) {
      return _overrideBaseUrl;
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/v1';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000/api/v1';
      default:
        return 'http://127.0.0.1:8000/api/v1';
    }
  }

  // API Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';
  static const String servicesEndpoint = '/services';
  static const String bookingsEndpoint = '/bookings';
  static const String userEndpoint = '/users/me';

  // Storage Keys
  static const String tokenKey = 'access_token';
  static const String userKey = 'user_data';

  // Validation
  static const int minPasswordLength = 6;
  static const int maxNameLength = 50;
}
