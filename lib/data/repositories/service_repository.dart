import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/service_model.dart';
import '../../services/api_client.dart';
import '../../core/config/api_config.dart';

class ServiceRepository extends ChangeNotifier {
  final ApiClient _apiClient;

  ServiceRepository([ApiClient? apiClient])
      : _apiClient = apiClient ?? ApiClient();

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
      final res =
          await _apiClient.dio.get(ApiConfig.services, queryParameters: {
        if (category != null) 'service_type': category,
        if (city != null) 'city': city,
      });
      final rawList = res.data is List
          ? res.data as List
          : (res.data['data'] as List? ?? []);
      _services = rawList.map((e) => ServiceModel.fromJson(e)).toList();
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
      // Fallback: add locally for demo
      final payload = Map<String, dynamic>.from(data);
      final newService = ServiceModel(
        id: 'svc_${DateTime.now().millisecondsSinceEpoch}',
        title: payload['name']?.toString() ?? payload['title']?.toString() ?? 'New Service',
        description: payload['description']?.toString() ?? '',
        category: payload['type']?.toString() ?? payload['category']?.toString() ?? 'hotel',
        price: double.tryParse(payload['price_range']?.toString() ?? '0') ?? 0,
        state: payload['state']?.toString() ?? '',
        city: payload['city']?.toString() ?? '',
        address: payload['address']?.toString() ?? '',
        latitude: (payload['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (payload['longitude'] as num?)?.toDouble() ?? 0,
        images: (payload['photos'] as List?)?.cast<String>() ?? (payload['images'] as List?)?.cast<String>() ?? [],
        vendorId: 'local_vendor',
        vendorName: 'Local Vendor',
        vendorPhone: payload['phone']?.toString() ?? '',
        isApproved: false,
        isActive: true,
        createdAt: DateTime.now(),
      );
      _services.insert(0, newService);
      notifyListeners();
      return true;
    }
  }

  Future<bool> approveService(String id) async {
    try {
      await _apiClient.dio.post('${ApiConfig.services}$id/approve');
      await fetchAll();
      return true;
    } catch (_) {
      // Fallback: approve locally
      final idx = _services.indexWhere((s) => s.id == id);
      if (idx != -1) {
        final old = _services[idx];
        _services[idx] = ServiceModel(
          id: old.id, title: old.title, description: old.description,
          category: old.category, price: old.price, state: old.state,
          city: old.city, address: old.address, latitude: old.latitude,
          longitude: old.longitude, images: old.images, vendorId: old.vendorId,
          vendorName: old.vendorName, vendorPhone: old.vendorPhone,
          rating: old.rating, reviewCount: old.reviewCount,
          isApproved: true, isActive: old.isActive,
          extraFields: old.extraFields, createdAt: old.createdAt,
        );
        notifyListeners();
      }
      return true;
    }
  }

  Future<bool> rejectService(String id) async {
    try {
      await _apiClient.dio.post('${ApiConfig.services}$id/reject');
      await fetchAll();
      return true;
    } catch (_) {
      _services.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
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
          state: 'Uttar Pradesh',
          city: 'Lucknow',
          address: 'Hazratganj, Lucknow',
          latitude: 26.8530,
          longitude: 80.9476,
          images: [
            'https://images.unsplash.com/photo-1524178232363-1fb2b075b655?w=800',
          ],
          vendorId: 'vendor_merit_path',
          vendorName: 'Merit Path Education',
          vendorPhone: '9876543210',
          rating: 4.7,
          reviewCount: 234,
          isApproved: true,
          createdAt: DateTime.now(),
          extraFields: {
            'batches': ['Foundation', 'Target', 'Interview'],
            'timings': '8 AM - 6 PM',
          },
        ),
        ServiceModel(
          id: 'svc_doctor_sharma',
          title: 'Dr. Ankit Sharma - Cardiologist',
          description:
              'Senior cardiologist at Max Hospital with 15 years of experience in interventional cardiology.',
          category: 'doctor',
          price: 800,
          state: 'Delhi',
          city: 'New Delhi',
          address: 'Max Hospital, Saket, New Delhi',
          latitude: 28.5274,
          longitude: 77.2190,
          images: [
            'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=800',
          ],
          vendorId: 'vendor_dr_sharma',
          vendorName: 'Dr. Ankit Sharma',
          vendorPhone: '9112233445',
          rating: 4.9,
          reviewCount: 412,
          isApproved: true,
          createdAt: DateTime.now(),
          extraFields: {
            'specialization': 'Interventional Cardiology',
            'experience': '15 years',
            'available_days': ['Mon', 'Wed', 'Fri', 'Sat'],
          },
        ),
        ServiceModel(
          id: 'svc_library_knowledge_hub',
          title: 'Knowledge Hub Library',
          description:
              'Air-conditioned co-study space with high-speed internet, lockers, and 24/7 access.',
          category: 'library',
          price: 1500,
          state: 'Uttar Pradesh',
          city: 'Noida',
          address: 'Sector 18, Atta Market, Noida',
          latitude: 28.5700,
          longitude: 77.3219,
          images: [
            'https://images.unsplash.com/photo-1521587760476-6c12a4b040da?w=800',
          ],
          vendorId: 'vendor_knowledge_hub',
          vendorName: 'Knowledge Hub',
          vendorPhone: '8800112233',
          rating: 4.6,
          reviewCount: 156,
          isApproved: true,
          createdAt: DateTime.now(),
          extraFields: {
            'seats': 120,
            'shifts': ['Morning', 'Evening', 'Full Day'],
            'amenities': ['WiFi', 'AC', 'Locker', 'Cafeteria'],
          },
        ),
        ServiceModel(
          id: 'svc_pg_greenview',
          title: 'GreenView PG for Men',
          description:
              'Furnished PG near Huda City Centre Metro with meals, laundry, and power backup.',
          category: 'pg',
          price: 9500,
          state: 'Haryana',
          city: 'Gurugram',
          address: 'Near Huda City Centre, Sector 44, Gurugram',
          latitude: 28.4595,
          longitude: 77.0266,
          images: [
            'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=800',
          ],
          vendorId: 'vendor_greenview',
          vendorName: 'GreenView Stays',
          vendorPhone: '9900887766',
          rating: 4.3,
          reviewCount: 63,
          isApproved: true,
          createdAt: DateTime.now(),
          extraFields: {
            'room_type': ['Single', 'Double', 'Triple'],
            'meals': 'Breakfast + Dinner',
            'amenities': ['WiFi', 'Laundry', 'Power Backup', 'RO Water'],
          },
        ),
      ];
}
