import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'payment_checkout_contract.dart';

class _RazorpayPaymentCheckoutService implements PaymentCheckoutService {
  Razorpay? _razorpay;

  @override
  Future<PaymentCheckoutResult> openCheckout(
    PaymentCheckoutRequest request,
  ) async {
    final platform = defaultTargetPlatform;
    if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
      return const PaymentCheckoutResult(
        status: PaymentCheckoutStatus.unsupported,
        errorMessage:
            'Live payment checkout is currently available on Android and iOS only.',
      );
    }

    dispose();
    final razorpay = Razorpay();
    _razorpay = razorpay;
    final completer = Completer<PaymentCheckoutResult>();

    void complete(PaymentCheckoutResult result) {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    razorpay.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      (dynamic response) {
        final successResponse = response as PaymentSuccessResponse;
        complete(
          PaymentCheckoutResult(
            status: PaymentCheckoutStatus.success,
            paymentId: successResponse.paymentId,
            orderId: successResponse.orderId ?? request.orderId,
            signature: successResponse.signature,
          ),
        );
      },
    );

    razorpay.on(
      Razorpay.EVENT_PAYMENT_ERROR,
      (dynamic response) {
        final failureResponse = response as PaymentFailureResponse;
        complete(
          PaymentCheckoutResult(
            status: failureResponse.code == Razorpay.PAYMENT_CANCELLED
                ? PaymentCheckoutStatus.cancelled
                : PaymentCheckoutStatus.failed,
            errorMessage: failureResponse.message,
          ),
        );
      },
    );

    razorpay.on(
      Razorpay.EVENT_EXTERNAL_WALLET,
      (dynamic response) {
        final walletResponse = response as ExternalWalletResponse;
        complete(
          PaymentCheckoutResult(
            status: PaymentCheckoutStatus.failed,
            errorMessage:
                '${walletResponse.walletName ?? 'External wallet'} flow was not completed.',
          ),
        );
      },
    );

    try {
      razorpay.open({
        'key': request.keyId,
        'amount': request.amountPaise,
        'name': request.merchantName,
        'description': request.description,
        'order_id': request.orderId,
        'retry': {
          'enabled': true,
          'max_count': 2,
        },
        'send_sms_hash': true,
        'prefill': {
          'name': request.customerName,
          'contact': request.customerPhone ?? '',
          'email': request.customerEmail ?? '',
        },
        'method': {
          'upi': request.preferredMethod == 'upi',
          'card': request.preferredMethod == 'card',
          'netbanking': request.preferredMethod == 'net_banking',
          'wallet': false,
          'emi': false,
          'paylater': false,
        },
        'theme': {
          'color': '#143B66',
        },
      });
    } catch (error) {
      complete(
        PaymentCheckoutResult(
          status: PaymentCheckoutStatus.failed,
          errorMessage: error.toString(),
        ),
      );
    }

    final result = await completer.future;
    dispose();
    return result;
  }

  @override
  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }
}

PaymentCheckoutService createPaymentCheckoutService() =>
    _RazorpayPaymentCheckoutService();
