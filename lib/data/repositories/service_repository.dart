import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/service_model.dart';
import '../../services/api_client.dart';
import '../../core/config/api_config.dart';

class ServiceRepository extends ChangeNotifier {
  final ApiClient _apiClient;

  ServiceRepository([ApiClient? apiClient]) : _apiClient = apiClient ?? ApiClient();

  List<ServiceModel> _services = [];
  bool _isLoading = false;
  String? _error;

  List<ServiceModel> get services => _services;
  List<ServiceModel> get approvedActiveServices =>
      _services.where((s) => s.isApproved && s.isActive).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<ServiceModel> byCategory(String cat) =>
      _services.where((s) => s.category == cat && s.isApproved).toList();

  Future<void> fetchAll({String? category, String? city}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _apiClient.dio.get(ApiConfig.services, queryParameters: {
        if (category != null) 'service_type': category,
        if (city != null) 'city': city,
      });
      final rawList =
          res.data is List ? res.data as List : (res.data['data'] as List? ?? []);
      _services = rawList
          .map((e) => ServiceModel.fromJson(e))
          .toList();
      if (_services.isEmpty) {
        _services = _fallbackServices();
      }
    } catch (e) {
      _error = e.toString();
      _services = _fallbackServices();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createService(Map<String, dynamic> data) async {
    try {
      final payload = Map<String, dynamic>.from(data);
      await _apiClient.dio.post(
        ApiConfig.services,
        data: {
          'name': payload['name'] ?? payload['title'],
          'type': payload['type'] ?? payload['category'],
          'description': payload['description'],
          'latitude': payload['latitude'] ?? 0,
          'longitude': payload['longitude'] ?? 0,
          'address': payload['address'] ?? '',
          'city': payload['city'] ?? '',
          'state': payload['state'],
          'country': payload['country'] ?? 'India',
          'pincode': payload['pincode'],
          'phone': payload['phone'] ?? payload['vendor_phone'],
          'email': payload['email'],
          'website': payload['website'],
          'price_range': payload['price_range'],
          'photos': payload['photos'] ?? payload['images'] ?? const [],
          'extra_data':
              payload['extra_data'] ?? payload['extra_fields'] ?? const {},
        },
      );
      await fetchAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> approveService(String id) async {
    try {
      await _apiClient.dio.post('${ApiConfig.services}$id/approve');
      await fetchAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rejectService(String id) async {
    try {
      await _apiClient.dio.post('${ApiConfig.services}$id/reject');
      await fetchAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> uploadPhoto(String filePath) async {
    try {
      final form = FormData.fromMap({
        'photo': await MultipartFile.fromFile(filePath),
      });
      final res = await _apiClient.dio.post(ApiConfig.uploadPhoto, data: form);
      return res.data['url'];
    } catch (_) {
      return null;
    }
  }

  List<ServiceModel> _fallbackServices() => [
        ServiceModel(
          id: 'svc_hotel_blue_orchid',
          title: 'Blue Orchid Residency',
          description:
              'Business hotel near Sector 62 with breakfast, fast WiFi, and airport pickup support.',
          category: 'hotel',
          price: 3200,
          state: 'Uttar Pradesh',
          city: 'Noida',
          address: 'Plot 14, Sector 62, Noida',
          latitude: 28.6280,
          longitude: 77.3649,
          images: [
            'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800',
          ],
          vendorId: 'vendor_blue_orchid',
          vendorName: 'Blue Orchid Hospitality',
          vendorPhone: '9810012456',
          rating: 4.4,
          reviewCount: 87,
          isApproved: true,
          createdAt: DateTime.now(),
          extraFields: {
            'amenities': ['WiFi', 'Breakfast', 'Parking', 'Room Service'],
            'check_in': '12:00 PM',
          },
        ),
        ServiceModel(
          id: 'svc_coaching_merit_path',
          title: 'Merit Path IAS Academy',
          description:
              'Civil services coaching with answer writing batches, weekly tests, and interview mentoring.',
          category: 'coaching',
          price: 48000,
          state: 'Delhi',
          city: 'New Delhi',
          address: '22 B, Mukherjee Nagar, New Delhi',
          latitude: 28.7006,
          longitude: 77.2040,
          images: [
            'https://images.unsplash.com/photo-1523240795612-9a054b0db644?w=800',
          ],
          vendorId: 'vendor_merit_path',
          vendorName: 'Merit Path Education',
          vendorPhone: '9899123400',
          rating: 4.7,
          reviewCount: 143,
          isApproved: false,
          extraFields: {
            'test_series': ['GS Prelims', 'CSAT', 'Mains Answer Writing'],
            'batch_timings': ['08:00 AM', '05:00 PM'],
          },
          createdAt: DateTime.now(),
        ),
      ];
}
