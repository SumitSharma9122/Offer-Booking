class UserModel {
  final String id;
  final String name;
  final String? email;
  final String? phone;
  final String? avatarUrl;
  final String role;
  final bool isActive;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.avatarUrl,
    required this.role,
    this.isActive = true,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'],
      phone: json['phone'],
      avatarUrl: json['avatar_url'],
      role: json['role'] ?? 'user',
      isActive: json['is_active'] ?? true,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}

class CoachingModel {
  final String id;
  final String name;
  final String? description;
  final double rating;
  final int reviewCount;
  final List<String> photos;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? timings;
  final String? contact;
  final int viewCount;
  final List<String> coursesOffered;
  final List<String> facilities;
  final List<TestSeriesModel> testSeries;

  CoachingModel({
    required this.id,
    required this.name,
    this.description,
    this.rating = 0,
    this.reviewCount = 0,
    this.photos = const [],
    this.address,
    this.latitude,
    this.longitude,
    this.timings,
    this.contact,
    this.viewCount = 0,
    this.coursesOffered = const [],
    this.facilities = const [],
    this.testSeries = const [],
  });

  factory CoachingModel.fromJson(Map<String, dynamic> json) {
    return CoachingModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['review_count'] ?? 0,
      photos: List<String>.from(json['photos'] ?? []),
      address: json['address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      timings: json['timings'],
      contact: json['contact'],
      viewCount: json['view_count'] ?? 0,
      coursesOffered: List<String>.from(json['courses_offered'] ?? const []),
      facilities: List<String>.from(json['facilities'] ?? const []),
      testSeries: (json['test_series'] as List?)
              ?.map((e) => TestSeriesModel.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class TestSeriesModel {
  final String id;
  final String title;
  final String? description;
  final double price;
  final bool isFree;
  final DateTime? startDate;
  final DateTime? endDate;
  final int totalTests;
  final int enrolledCount;

  TestSeriesModel({
    required this.id,
    required this.title,
    this.description,
    this.price = 0,
    this.isFree = true,
    this.startDate,
    this.endDate,
    this.totalTests = 0,
    this.enrolledCount = 0,
  });

  factory TestSeriesModel.fromJson(Map<String, dynamic> json) {
    return TestSeriesModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      price: (json['price'] ?? 0).toDouble(),
      isFree: json['is_free'] ?? true,
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'])
          : null,
      endDate:
          json['end_date'] != null ? DateTime.tryParse(json['end_date']) : null,
      totalTests: json['total_tests'] ?? 0,
      enrolledCount: json['enrolled_count'] ?? 0,
    );
  }
}

class HotelModel {
  final String id;
  final String name;
  final String? description;
  final double rating;
  final int reviewCount;
  final List<String> photos;
  final String? address;
  final double? latitude;
  final double? longitude;
  final List<String> amenities;
  final double priceFrom;
  final int viewCount;
  final List<RoomModel> rooms;

  HotelModel({
    required this.id,
    required this.name,
    this.description,
    this.rating = 0,
    this.reviewCount = 0,
    this.photos = const [],
    this.address,
    this.latitude,
    this.longitude,
    this.amenities = const [],
    this.priceFrom = 0,
    this.viewCount = 0,
    this.rooms = const [],
  });

  factory HotelModel.fromJson(Map<String, dynamic> json) {
    return HotelModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['review_count'] ?? 0,
      photos: List<String>.from(json['photos'] ?? []),
      address: json['address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      amenities: List<String>.from(json['amenities'] ?? []),
      priceFrom: (json['price_from'] ?? 0).toDouble(),
      viewCount: json['view_count'] ?? 0,
      rooms: (json['rooms'] as List?)
              ?.map((e) => RoomModel.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class RoomModel {
  final String id;
  final String hotelId;
  final String roomType;
  final double pricePerNight;
  final int maxGuests;
  final int availableCount;
  final String? cancellationPolicy;
  final List<String> amenities;
  final List<String> photos;

  RoomModel({
    required this.id,
    required this.hotelId,
    required this.roomType,
    required this.pricePerNight,
    this.maxGuests = 2,
    this.availableCount = 1,
    this.cancellationPolicy,
    this.amenities = const [],
    this.photos = const [],
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'] ?? '',
      hotelId: json['hotel_id'] ?? '',
      roomType: json['room_type'] ?? '',
      pricePerNight: (json['price_per_night'] ?? 0).toDouble(),
      maxGuests: json['max_guests'] ?? 2,
      availableCount: json['available_count'] ?? 1,
      cancellationPolicy: json['cancellation_policy'],
      amenities: List<String>.from(json['amenities'] ?? []),
      photos: List<String>.from(json['photos'] ?? []),
    );
  }
}

class PGModel {
  final String id;
  final String title;
  final String? description;
  final double rent;
  final double rating;
  final int reviewCount;
  final List<String> photos;
  final String? address;
  final double? latitude;
  final double? longitude;
  final List<String> amenities;
  final int availableRooms;
  final DateTime? availableFrom;
  final int viewCount;

  PGModel({
    required this.id,
    required this.title,
    this.description,
    this.rent = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.photos = const [],
    this.address,
    this.latitude,
    this.longitude,
    this.amenities = const [],
    this.availableRooms = 1,
    this.availableFrom,
    this.viewCount = 0,
  });

  factory PGModel.fromJson(Map<String, dynamic> json) {
    return PGModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      rent: (json['rent'] ?? 0).toDouble(),
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['review_count'] ?? 0,
      photos: List<String>.from(json['photos'] ?? []),
      address: json['address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      amenities: List<String>.from(json['amenities'] ?? []),
      availableRooms: json['available_rooms'] ?? 1,
      availableFrom: json['available_from'] != null
          ? DateTime.tryParse(json['available_from'])
          : null,
      viewCount: json['view_count'] ?? 0,
    );
  }
}

class LibraryModel {
  final String id;
  final String name;
  final String? description;
  final double rating;
  final int reviewCount;
  final List<String> photos;
  final String? address;
  final double? latitude;
  final double? longitude;
  final int seatingCapacity;
  final String? timings;
  final double membershipFee;
  final List<StudyMaterialModel> studyMaterials;
  final List<TestSeriesModel> testSeries;

  LibraryModel({
    required this.id,
    required this.name,
    this.description,
    this.rating = 0,
    this.reviewCount = 0,
    this.photos = const [],
    this.address,
    this.latitude,
    this.longitude,
    this.seatingCapacity = 50,
    this.timings,
    this.membershipFee = 0,
    this.studyMaterials = const [],
    this.testSeries = const [],
  });

  factory LibraryModel.fromJson(Map<String, dynamic> json) {
    return LibraryModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['review_count'] ?? 0,
      photos: List<String>.from(json['photos'] ?? []),
      address: json['address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      seatingCapacity: json['seating_capacity'] ?? 50,
      timings: json['timings'],
      membershipFee: (json['membership_fee'] ?? 0).toDouble(),
      studyMaterials: (json['study_materials'] as List?)
              ?.map((e) => StudyMaterialModel.fromJson(e))
              .toList() ??
          [],
      testSeries: (json['test_series'] as List?)
              ?.map((e) => TestSeriesModel.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class StudyMaterialModel {
  final String id;
  final String title;
  final String? description;
  final String fileType;
  final String? fileUrl;
  final String? subject;

  StudyMaterialModel({
    required this.id,
    required this.title,
    this.description,
    this.fileType = 'pdf',
    this.fileUrl,
    this.subject,
  });

  factory StudyMaterialModel.fromJson(Map<String, dynamic> json) {
    return StudyMaterialModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      fileType: json['file_type'] ?? 'pdf',
      fileUrl: json['file_url'],
      subject: json['subject'],
    );
  }
}

class DoctorModel {
  final String id;
  final String name;
  final String speciality;
  final double fee;
  final double rating;
  final int reviewCount;
  final String? photoUrl;
  final int experienceYears;
  final String? education;
  final String? clinicAddress;
  final double? latitude;
  final double? longitude;
  final String consultationType;
  final List<DoctorSlotModel> slots;

  DoctorModel({
    required this.id,
    required this.name,
    required this.speciality,
    this.fee = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.photoUrl,
    this.experienceYears = 0,
    this.education,
    this.clinicAddress,
    this.latitude,
    this.longitude,
    this.consultationType = 'both',
    this.slots = const [],
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    return DoctorModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      speciality: json['speciality'] ?? '',
      fee: (json['fee'] ?? 0).toDouble(),
      rating: (json['rating'] ?? 0).toDouble(),
      reviewCount: json['review_count'] ?? 0,
      photoUrl: json['photo_url'],
      experienceYears: json['experience_years'] ?? 0,
      education: json['education'],
      clinicAddress: json['clinic_address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      consultationType: json['consultation_type'] ?? 'both',
      slots: (json['slots'] as List?)
              ?.map((e) => DoctorSlotModel.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class DoctorSlotModel {
  final String id;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final int slotDurationMinutes;

  DoctorSlotModel({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.slotDurationMinutes = 30,
  });

  factory DoctorSlotModel.fromJson(Map<String, dynamic> json) {
    return DoctorSlotModel(
      id: json['id'] ?? '',
      dayOfWeek: json['day_of_week'] ?? 0,
      startTime: json['start_time'] ?? '09:00',
      endTime: json['end_time'] ?? '17:00',
      slotDurationMinutes: json['slot_duration_minutes'] ?? 30,
    );
  }
}

class StoreModel {
  final String id;
  final String name;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? category;
  final double rating;
  final String? photoUrl;

  StoreModel({
    required this.id,
    required this.name,
    this.address,
    this.latitude,
    this.longitude,
    this.category,
    this.rating = 0,
    this.photoUrl,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    return StoreModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      category: json['category'],
      rating: (json['rating'] ?? 0).toDouble(),
      photoUrl: json['photo_url'],
    );
  }
}

class DealModel {
  final String id;
  final String storeId;
  final String? storeName;
  final String title;
  final String? description;
  final int discountPercentage;
  final double? originalPrice;
  final double? discountedPrice;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final String? imageUrl;
  final String? couponCode;
  final int redemptionCount;
  final StoreModel? store;

  DealModel({
    required this.id,
    required this.storeId,
    this.storeName,
    required this.title,
    this.description,
    this.discountPercentage = 0,
    this.originalPrice,
    this.discountedPrice,
    this.validFrom,
    this.validUntil,
    this.imageUrl,
    this.couponCode,
    this.redemptionCount = 0,
    this.store,
  });

  factory DealModel.fromJson(Map<String, dynamic> json) {
    return DealModel(
      id: json['id'] ?? '',
      storeId: json['store_id'] ?? '',
      storeName: json['store_name'],
      title: json['title'] ?? '',
      description: json['description'],
      discountPercentage: json['discount_percentage'] ?? 0,
      originalPrice: json['original_price']?.toDouble(),
      discountedPrice: json['discounted_price']?.toDouble(),
      validFrom: json['valid_from'] != null
          ? DateTime.tryParse(json['valid_from'])
          : null,
      validUntil: json['valid_until'] != null
          ? DateTime.tryParse(json['valid_until'])
          : null,
      imageUrl: json['image_url'],
      couponCode: json['coupon_code'],
      redemptionCount: json['redemption_count'] ?? 0,
      store: json['store'] != null ? StoreModel.fromJson(json['store']) : null,
    );
  }
}

class GlobalOfferModel {
  final String id;
  final String title;
  final String? subtitle;
  final String? description;
  final int discountPercentage;
  final DateTime? validUntil;
  final String? imageUrl;
  final String? targetLink;

  GlobalOfferModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.description,
    this.discountPercentage = 0,
    this.validUntil,
    this.imageUrl,
    this.targetLink,
  });

  factory GlobalOfferModel.fromJson(Map<String, dynamic> json) {
    return GlobalOfferModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      subtitle: json['subtitle'],
      description: json['description'],
      discountPercentage: json['discount_percentage'] ?? 0,
      validUntil: json['valid_until'] != null
          ? DateTime.tryParse(json['valid_until'])
          : null,
      imageUrl: json['image_url'],
      targetLink: json['target_link'],
    );
  }
}

class BookingModel {
  final String id;
  final String? bookingNumber;
  final String bookingType;
  final String? serviceId;
  final String itemId;
  final String? itemName;
  final DateTime? startDate;
  final DateTime? endDate;
  final double totalPrice;
  final String status;
  final String? paymentStatus;
  final int guestCount;
  final String? specialRequests;
  final DateTime createdAt;

  BookingModel({
    required this.id,
    this.bookingNumber,
    required this.bookingType,
    this.serviceId,
    required this.itemId,
    this.itemName,
    this.startDate,
    this.endDate,
    this.totalPrice = 0,
    this.status = 'pending',
    this.paymentStatus,
    this.guestCount = 1,
    this.specialRequests,
    required this.createdAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final guestDetails = json['guest_details'];
    final guestCount = json['guest_count'] ??
        json['guests'] ??
        (guestDetails is Map<String, dynamic>
            ? guestDetails['guests'] ?? guestDetails['guest_count']
            : null) ??
        1;

    return BookingModel(
      id: json['id'] ?? '',
      bookingNumber: json['booking_number'],
      bookingType: json['booking_type'] ?? '',
      serviceId: json['service_id'],
      itemId: json['item_id'] ?? json['service_id'] ?? '',
      itemName: json['item_name'] ?? json['service_name'] ?? json['name'],
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'])
          : null,
      endDate:
          json['end_date'] != null ? DateTime.tryParse(json['end_date']) : null,
      totalPrice: (json['total_price'] ?? json['total_amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      paymentStatus: json['payment_status'],
      guestCount: guestCount is num ? guestCount.toInt() : 1,
      specialRequests: json['special_requests'] ?? json['notes'],
      createdAt:
          DateTime.tryParse(json['created_at'] ?? json['booking_date'] ?? '') ??
              DateTime.now(),
    );
  }
}

class AppointmentModel {
  final String id;
  final String doctorId;
  final DateTime appointmentDate;
  final String startTime;
  final String? endTime;
  final String status;
  final String? symptoms;
  final String? meetingLink;
  final double consultationFee;

  AppointmentModel({
    required this.id,
    required this.doctorId,
    required this.appointmentDate,
    required this.startTime,
    this.endTime,
    this.status = 'pending',
    this.symptoms,
    this.meetingLink,
    this.consultationFee = 0,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'] ?? '',
      doctorId: json['doctor_id'] ?? '',
      appointmentDate:
          DateTime.tryParse(json['appointment_date'] ?? '') ?? DateTime.now(),
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'],
      status: json['status'] ?? 'pending',
      symptoms: json['symptoms'],
      meetingLink: json['meeting_link'],
      consultationFee: (json['consultation_fee'] ?? 0).toDouble(),
    );
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String? body;
  final String? notificationType;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    this.body,
    this.notificationType,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      body: json['body'],
      notificationType: json['notification_type'],
      data: json['data'] ?? {},
      isRead: json['is_read'] ?? false,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}

class CategoryModel {
  final String id;
  final String name;
  final String icon;
  final String color;
  final int count;

  CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.count = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? 'category',
      color: json['color'] ?? '#6366F1',
      count: json['count'] ?? 0,
    );
  }
}

class LibrarySeatBookingModel {
  final String id;
  final String libraryId;
  final int seatNumber;
  final DateTime bookingDate;
  final String? startTime;
  final String? endTime;
  final String status;

  LibrarySeatBookingModel({
    required this.id,
    required this.libraryId,
    required this.seatNumber,
    required this.bookingDate,
    this.startTime,
    this.endTime,
    this.status = 'confirmed',
  });

  factory LibrarySeatBookingModel.fromJson(Map<String, dynamic> json) {
    return LibrarySeatBookingModel(
      id: json['id'] ?? '',
      libraryId: json['library_id'] ?? '',
      seatNumber: json['seat_number'] ?? 0,
      bookingDate:
          DateTime.tryParse(json['booking_date'] ?? '') ?? DateTime.now(),
      startTime: json['start_time'],
      endTime: json['end_time'],
      status: json['status'] ?? 'confirmed',
    );
  }
}
