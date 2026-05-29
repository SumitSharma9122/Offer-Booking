import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _overrideBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl {
    if (_overrideBaseUrl.isNotEmpty) {
      return _overrideBaseUrl;
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/v1';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000/api/v1';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:8000/api/v1';
      default:
        return 'http://127.0.0.1:8000/api/v1';
    }
  }

  static const Duration timeout = Duration(seconds: 30);

  // Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String updateFcmToken = '/auth/fcm-token';
  static const String services = '/services/';
  static const String categories = '/dashboard/categories';
  static const String offers = '/dashboard/offers';
  static const String dashboardTrending = '/dashboard/trending';
  static const String bookings = '/bookings/';
  static const String myBookings = '/bookings/my-bookings';
  static const String availableSlots = '/bookings/available-slots/';
  static const String notificationsList = '/notifications/list';
  static const String notificationsMarkRead = '/notifications/mark-read';
  static const String notificationsMarkAllRead = '/notifications/mark-all-read';
  static const String notificationsSettings = '/notifications/settings';
  static const String dashboardPanel = '/dashboard/panel';
  static const String uploadPhoto = '/upload/photo';
  static const String adminServices = '/admin/services';
  static const String adminApprove = '/admin/services/approve';
}
