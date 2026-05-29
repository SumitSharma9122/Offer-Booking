class PaymentMethodModel {
  final String id;
  final String type;
  final String provider;
  final String? lastFour;
  final bool isDefault;

  PaymentMethodModel({
    required this.id,
    required this.type,
    required this.provider,
    this.lastFour,
    required this.isDefault,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      provider: json['provider'] ?? '',
      lastFour: json['last_four'],
      isDefault: json['is_default'] ?? false,
    );
  }
}
