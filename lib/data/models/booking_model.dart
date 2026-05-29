class BookingModel {
  final String id;
  final String serviceId;
  final String serviceTitle;
  final String userId;
  final String userName;
  final String userPhone;
  final DateTime bookingDate;
  final DateTime checkIn;
  final DateTime? checkOut;
  final double amount;
  final String status; // pending, confirmed, cancelled, completed
  final String paymentStatus;
  final String slotTime;
  final String notes;
  final String bookingType;

  BookingModel({
    required this.id,
    required this.serviceId,
    required this.serviceTitle,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.bookingDate,
    required this.checkIn,
    this.checkOut,
    required this.amount,
    this.status = 'pending',
    this.paymentStatus = 'pending',
    this.slotTime = '',
    this.notes = '',
    this.bookingType = 'service',
  });

  factory BookingModel.fromJson(Map<String, dynamic> j) => BookingModel(
        id: j['id']?.toString() ?? '',
        serviceId: j['service_id']?.toString() ?? '',
        serviceTitle: j['service_title'] ?? j['item_name'] ?? '',
        userId: j['user_id']?.toString() ?? '',
        userName: j['user_name'] ?? '',
        userPhone: j['user_phone'] ?? '',
        bookingDate:
            DateTime.tryParse(j['booking_date'] ?? j['created_at'] ?? '') ??
                DateTime.now(),
        checkIn: DateTime.tryParse(j['check_in'] ?? j['start_date'] ?? '') ??
            DateTime.now(),
        checkOut: j['check_out'] != null
            ? DateTime.tryParse(j['check_out'])
            : j['end_date'] != null
                ? DateTime.tryParse(j['end_date'])
                : null,
        amount: (j['amount'] ?? j['total_amount'] ?? 0).toDouble(),
        status: j['status'] ?? 'pending',
        paymentStatus: j['payment_status'] ?? 'pending',
        slotTime: (j['slot_time'] ?? j['time_slot'] ?? '').toString(),
        notes: (j['notes'] ?? j['symptoms'] ?? '').toString(),
        bookingType: (j['booking_type'] ?? 'service').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'service_id': serviceId,
        'service_title': serviceTitle,
        'user_id': userId,
        'user_name': userName,
        'user_phone': userPhone,
        'booking_date': bookingDate.toIso8601String(),
        'check_in': checkIn.toIso8601String(),
        'check_out': checkOut?.toIso8601String(),
        'amount': amount,
        'status': status,
        'payment_status': paymentStatus,
        'slot_time': slotTime,
        'notes': notes,
        'booking_type': bookingType,
      };
}
