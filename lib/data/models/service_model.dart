double _parseServicePrice(Map<String, dynamic> json) {
  final rawPrice = json['price'];
  if (rawPrice is num) {
    return rawPrice.toDouble();
  }

  final priceRange = (json['price_range'] ?? '').toString();
  final match = RegExp(
    r'(\d+(?:\.\d+)?)',
  ).firstMatch(priceRange.replaceAll(',', ''));
  return double.tryParse(match?.group(1) ?? '') ?? 0;
}

Map<String, dynamic> _sanitizeExtraFields(Map<String, dynamic> raw) {
  final cleaned = <String, dynamic>{};
  for (final entry in raw.entries) {
    final key = entry.key.toLowerCase().trim();
    if (key.contains('photo') ||
        key.contains('image') ||
        key.contains('gallery')) {
      continue;
    }
    cleaned[entry.key] = entry.value;
  }
  return cleaned;
}

class ServiceModel {
  final String id;
  final String title;
  final String description;
  final String category; // hotel, coaching, doctor, library, pg
  final double price;
  final String state;
  final String city;
  final String address;
  final double latitude;
  final double longitude;
  final List<String> images;
  final String vendorId;
  final String vendorName;
  final String vendorPhone;
  final double rating;
  final int reviewCount;
  final bool isApproved;
  final bool isActive;
  final Map<String, dynamic> extraFields; // dynamic fields per category
  final DateTime createdAt;

  ServiceModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.state,
    required this.city,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.images,
    required this.vendorId,
    required this.vendorName,
    required this.vendorPhone,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isApproved = false,
    this.isActive = true,
    this.extraFields = const {},
    required this.createdAt,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) => ServiceModel(
        id: json['id']?.toString() ?? '',
        title: json['title'] ?? json['name'] ?? '',
        description: json['description'] ?? '',
        category: json['category'] ?? json['type'] ?? '',
        price: _parseServicePrice(json),
        state: json['state'] ?? '',
        city: json['city'] ?? '',
        address: json['address'] ?? '',
        latitude: (json['latitude'] ?? 0).toDouble(),
        longitude: (json['longitude'] ?? 0).toDouble(),
        images: List<String>.from(json['images'] ?? json['photos'] ?? []),
        vendorId:
            json['vendor_id']?.toString() ?? json['owner_id']?.toString() ?? '',
        vendorName: json['vendor_name'] ?? '',
        vendorPhone: json['vendor_phone'] ?? json['phone'] ?? '',
        rating: (json['rating'] ?? json['avg_rating'] ?? 0).toDouble(),
        reviewCount: json['review_count'] ?? json['total_reviews'] ?? 0,
        isApproved: json['is_approved'] ?? (json['status'] == 'approved'),
        isActive: json['is_active'] ?? true,
        extraFields: _sanitizeExtraFields(
          Map<String, dynamic>.from(
            json['extra_fields'] ?? json['extra_data'] ?? {},
          ),
        ),
        createdAt:
            DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'price': price,
        'state': state,
        'city': city,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'images': images,
        'vendor_id': vendorId,
        'vendor_name': vendorName,
        'vendor_phone': vendorPhone,
        'rating': rating,
        'review_count': reviewCount,
        'is_approved': isApproved,
        'is_active': isActive,
        'extra_fields': extraFields,
        'created_at': createdAt.toIso8601String(),
      };
}
