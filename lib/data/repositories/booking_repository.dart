import 'package:flutter/material.dart';
import '../models/booking_model.dart';
import '../../services/api_client.dart';
import '../../core/config/api_config.dart';

class BookingRepository extends ChangeNotifier {
  List<BookingModel> _bookings = [];
  bool _isLoading = false;

  List<BookingModel> get bookings => _bookings;
  bool get isLoading => _isLoading;

  Future<void> fetchMyBookings() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await ApiClient().dio.get(ApiConfig.myBookings);
      final rawList =
          res.data is List ? res.data as List : (res.data['data'] as List? ?? []);
      _bookings = rawList
          .map((e) => BookingModel.fromJson(e))
          .toList();
    } catch (_) {
      _bookings = [];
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
      return false;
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
      return false;
    }
  }
}
