import 'package:flutter/material.dart';

import '../../core/config/api_config.dart';
import '../../services/api_client.dart';

class ManagementRepository extends ChangeNotifier {
  final ApiClient _apiClient;

  ManagementRepository([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient();

  Map<String, dynamic>? _panel;
  bool _isLoading = false;

  Map<String, dynamic>? get panel => _panel;
  bool get isLoading => _isLoading;

  Future<void> fetchPanel() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _apiClient.get(ApiConfig.dashboardPanel);
      _panel = Map<String, dynamic>.from(res.data['data'] ?? const {});
    } catch (_) {
      // Mock data for local demo mode
      _panel = {
        'total_bookings': 12,
        'monthly_revenue': 45800,
        'active_services': 3,
        'rating': 4.8,
        'recent_bookings': [
          {
            'id': 'BKG-9901',
            'user_name': 'Sumit Sharma',
            'service_name': 'Blue Orchid Residency',
            'status': 'confirmed',
            'amount': 3200,
            'date': DateTime.now().toIso8601String(),
          },
          {
            'id': 'BKG-9902',
            'user_name': 'Rahul Verma',
            'service_name': 'Dr. Ankit Sharma Consult',
            'status': 'pending',
            'amount': 800,
            'date': DateTime.now().toIso8601String(),
          }
        ],
      };
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> ownerReviewBooking(String bookingId, String status) async {
    try {
      await _apiClient.post(
        '${ApiConfig.bookings}$bookingId/owner-review',
        queryParameters: {'status': status},
      );
      await fetchPanel();
      return true;
    } catch (_) {
      return false;
    }
  }
}
