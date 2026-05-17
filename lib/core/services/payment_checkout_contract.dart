import 'package:flutter/foundation.dart';

enum PaymentCheckoutStatus {
  success,
  failed,
  cancelled,
  unsupported,
}

@immutable
class PaymentCheckoutRequest {
  final String keyId;
  final String orderId;
  final int amountPaise;
  final String merchantName;
  final String description;
  final String customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String preferredMethod;

  const PaymentCheckoutRequest({
    required this.keyId,
    required this.orderId,
    required this.amountPaise,
    required this.merchantName,
    required this.description,
    required this.customerName,
    this.customerEmail,
    this.customerPhone,
    required this.preferredMethod,
  });
}

@immutable
class PaymentCheckoutResult {
  final PaymentCheckoutStatus status;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? errorMessage;

  const PaymentCheckoutResult({
    required this.status,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorMessage,
  });

  bool get isSuccess => status == PaymentCheckoutStatus.success;
}

abstract class PaymentCheckoutService {
  Future<PaymentCheckoutResult> openCheckout(PaymentCheckoutRequest request);

  void dispose();
}
