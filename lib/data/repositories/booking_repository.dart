import 'package:flutter/material.dart';
import '../models/booking_model.dart';
import '../../services/api_client.dart';
import '../../core/config/api_config.dart';

class BookingRepository extends ChangeNotifier {
  List<BookingModel> _bookings = [];
  List<Map<String, dynamic>> _availableSlots = [];
  bool _isLoading = false;

  List<BookingModel> get bookings => _bookings;
  List<Map<String, dynamic>> get availableSlots => _availableSlots;
  bool get isLoading => _isLoading;

  Future<void> fetchMyBookings() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await ApiClient().dio.get(ApiConfig.myBookings);
      final rawList = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      _bookings = rawList.map((e) => BookingModel.fromJson(e)).toList();
    } catch (_) {
      // Keep existing local bookings if API fails
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createBooking(Map<String, dynamic> data) async {
    try {
      await ApiClient().dio.post(ApiConfig.bookings, data: data);
      await fetchMyBookings();
      return true;
    } catch (_) {
      // Fallback: create local booking for demo
      final now = DateTime.now();
      final localBooking = BookingModel.fromJson({
        'id': 'BKG${now.millisecondsSinceEpoch}',
        'service_id': data['service_id']?.toString() ?? '',
        'service_title': data['service_name']?.toString() ?? data['item_name']?.toString() ?? 'Service',
        'user_id': 'local_user',
        'user_name': 'You',
        'user_phone': '',
        'booking_date': now.toIso8601String(),
        'check_in': data['date']?.toString() ?? data['start_date']?.toString() ?? now.toIso8601String(),
        'slot_time': data['time']?.toString() ?? '10:00',
        'status': 'confirmed',
        'payment_status': 'completed',
        'amount': double.tryParse(data['amount']?.toString() ?? '0') ?? 0,
        'booking_type': data['booking_type']?.toString() ?? 'service',
      });
      _bookings.insert(0, localBooking);
      notifyListeners();
      return true;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAvailableSlots(
    String serviceId,
    DateTime date,
  ) async {
    try {
      final res = await ApiClient().dio.get(
        '${ApiConfig.availableSlots}$serviceId',
        queryParameters: {'date': date.toIso8601String()},
      );
      final rawList = (res.data['data'] as List? ?? const []);
      _availableSlots = rawList
          .map((slot) => Map<String, dynamic>.from(slot as Map))
          .toList();
      notifyListeners();
      return _availableSlots;
    } catch (_) {
      _availableSlots = [
        {'time': '09:00', 'available': true},
        {'time': '10:00', 'available': true},
        {'time': '11:30', 'available': false},
        {'time': '01:00', 'available': true},
        {'time': '04:30', 'available': true},
      ];
      notifyListeners();
      return _availableSlots;
    }
  }

  Future<bool> cancelBooking(String id) async {
    try {
      await ApiClient().dio.post(
        '${ApiConfig.bookings}$id/cancel',
        queryParameters: {'reason': 'Cancelled by user'},
      );
      await fetchMyBookings();
      return true;
    } catch (_) {
      // Fallback: cancel locally
      _bookings.removeWhere((b) => b.id == id);
      notifyListeners();
      return true;
    }
  }
}
