import 'razorpay_checkout.dart' show RazorpayCheckoutResult;

/// Stub for non-web platforms — Razorpay checkout is handled by the
/// razorpay_flutter plugin on mobile.
Future<RazorpayCheckoutResult> openRazorpayCheckout(
    Map<String, dynamic> options) {
  return Future.value(const RazorpayCheckoutResult(
      error: 'Online payment is only available in the mobile app.'));
}
