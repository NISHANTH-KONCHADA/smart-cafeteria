/// Platform-agnostic Razorpay checkout entry point.
///
/// On web this opens Razorpay's checkout.js modal; on other platforms
/// it reports that checkout is unavailable (the razorpay_flutter plugin
/// is used directly there).
library;

import 'razorpay_checkout_stub.dart'
    if (dart.library.html) 'razorpay_checkout_web.dart' as impl;

/// Result of a Razorpay checkout attempt.
class RazorpayCheckoutResult {
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? error;

  const RazorpayCheckoutResult({
    this.paymentId,
    this.orderId,
    this.signature,
    this.error,
  });

  bool get isSuccess =>
      paymentId != null && orderId != null && signature != null;
}

/// Opens the Razorpay checkout modal and completes when the payment
/// succeeds, fails, or is dismissed.
Future<RazorpayCheckoutResult> openRazorpayCheckout(
        Map<String, dynamic> options) =>
    impl.openRazorpayCheckout(options);
