import 'package:flutter/material.dart';

import '../../core/config/api_config.dart';
import '../../services/api_client.dart';
import '../models/models.dart' show NotificationModel;

class NotificationRepository extends ChangeNotifier {
  final ApiClient _apiClient;

  NotificationRepository([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient();

  List<NotificationModel> _items = [];
  Map<String, dynamic> _settings = {
    'email_notifications': true,
    'push_notifications': true,
    'booking_updates': true,
    'offers_and_deals': true,
    'marketing_emails': false,
  };
  bool _isLoading = false;
  int _unreadCount = 0;

  List<NotificationModel> get items => _items;
  Map<String, dynamic> get settings => _settings;
  bool get isLoading => _isLoading;
  int get unreadCount => _unreadCount;

  Future<void> fetchNotifications() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _apiClient.get(ApiConfig.notificationsList);
      final data = res.data['data'];
      final rawItems = data is Map<String, dynamic>
          ? (data['items'] as List? ?? const [])
          : (res.data['data'] as List? ?? const []);
      _items = rawItems
          .map((item) =>
              NotificationModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      _unreadCount = data is Map<String, dynamic>
          ? (data['unread_count'] ?? 0) as int
          : _items.where((item) => !item.isRead).length;
    } catch (_) {
      _items = _fallbackNotifications();
      _unreadCount = _items.where((item) => !item.isRead).length;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSettings() async {
    try {
      final res = await _apiClient.get(ApiConfig.notificationsSettings);
      final data = res.data['data'];
      if (data is Map<String, dynamic>) {
        _settings = Map<String, dynamic>.from(data);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> markAllRead() async {
    try {
      await _apiClient.dio.put(ApiConfig.notificationsMarkAllRead);
      _items = _items
          .map(
            (item) => NotificationModel(
              id: item.id,
              title: item.title,
              body: item.body,
              notificationType: item.notificationType,
              data: item.data,
              isRead: true,
              createdAt: item.createdAt,
            ),
          )
          .toList();
      _unreadCount = 0;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateSettings(Map<String, dynamic> nextSettings) async {
    try {
      final res = await _apiClient.dio.put(
        ApiConfig.notificationsSettings,
        data: nextSettings,
      );
      final data = res.data['data'];
      if (data is Map<String, dynamic>) {
        _settings = Map<String, dynamic>.from(data);
      } else {
        _settings = Map<String, dynamic>.from(nextSettings);
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  List<NotificationModel> _fallbackNotifications() => [
        NotificationModel(
          id: 'n1',
          title: 'Doctor appointment request received',
          body: 'Dr. Priya Sharma slot booking is awaiting acceptance.',
          notificationType: 'booking',
          isRead: false,
          createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
        NotificationModel(
          id: 'n2',
          title: 'Hotel post submitted',
          body: 'Your hotel listing is under admin review and map-ready.',
          notificationType: 'approval',
          isRead: false,
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        NotificationModel(
          id: 'n3',
          title: 'Library booking successful',
          body: 'Morning study seat has been reserved for tomorrow.',
          notificationType: 'booking',
          isRead: true,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ];
}
