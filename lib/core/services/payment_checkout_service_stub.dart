import 'payment_checkout_contract.dart';

class _UnsupportedPaymentCheckoutService implements PaymentCheckoutService {
  @override
  void dispose() {}

  @override
  Future<PaymentCheckoutResult> openCheckout(
    PaymentCheckoutRequest request,
  ) async {
    return const PaymentCheckoutResult(
      status: PaymentCheckoutStatus.unsupported,
      errorMessage:
          'Live payment checkout is currently available on Android and iOS only.',
    );
  }
}

PaymentCheckoutService createPaymentCheckoutService() =>
    _UnsupportedPaymentCheckoutService();
