class ApiConfig {
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';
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
  static const String uploadPhoto = '/upload/photo';
  static const String adminServices = '/admin/services';
  static const String adminApprove = '/admin/services/approve';
}
