import 'payment_checkout_contract.dart';
import 'payment_checkout_service_stub.dart'
    if (dart.library.io) 'payment_checkout_service_mobile.dart' as impl;

PaymentCheckoutService createPaymentCheckoutService() =>
    impl.createPaymentCheckoutService();
