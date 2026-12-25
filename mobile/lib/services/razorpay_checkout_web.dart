/// Web implementation of Razorpay checkout using checkout.js.
///
/// Injects Razorpay's checkout script plus a small bridge that exposes
/// `window.__rzpCheckoutOpen(optsJson)`. Callbacks are registered on
/// `window` per checkout attempt and resolve a [Completer].
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;

import 'razorpay_checkout.dart' show RazorpayCheckoutResult;

bool _bridgeInjected = false;

void _injectBridge() {
  if (_bridgeInjected) return;
  _bridgeInjected = true;

  final checkoutScript = web.HTMLScriptElement()
    ..src = 'https://checkout.razorpay.com/v1/checkout.js'
    ..id = 'razorpay-checkout-js';
  web.document.head!.append(checkoutScript);

  final bridge = web.HTMLScriptElement()
    ..id = 'rzp-web-bridge'
    ..text = '''
window.__rzpCheckoutOpen = function(optsJson) {
  try {
    var opts = JSON.parse(optsJson);
    opts.handler = function(resp) {
      if (window.__rzpOnSuccess) window.__rzpOnSuccess(JSON.stringify(resp));
    };
    opts.modal = opts.modal || {};
    opts.modal.ondismiss = function() {
      if (window.__rzpOnDismiss) window.__rzpOnDismiss();
    };
    var rzp = new Razorpay(opts);
    rzp.on('payment.failed', function(resp) {
      var desc = 'Payment failed';
      try {
        desc = (resp && resp.error && resp.error.description) || desc;
      } catch (e) {}
      if (window.__rzpOnFailure) window.__rzpOnFailure(desc);
    });
    rzp.open();
  } catch (e) {
    if (window.__rzpOnFailure) {
      window.__rzpOnFailure('Could not open payment: ' + e);
    }
  }
};
''';
  web.document.head!.append(bridge);
}

Future<bool> _waitForRazorpay() async {
  final w = web.window as JSObject;
  for (var i = 0; i < 100; i++) {
    if (w.hasProperty('Razorpay'.toJS).toDart) return true;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return false;
}

Future<RazorpayCheckoutResult> openRazorpayCheckout(
    Map<String, dynamic> options) async {
  _injectBridge();

  if (!await _waitForRazorpay()) {
    return const RazorpayCheckoutResult(
        error: 'Payment gateway failed to load. Check your connection.');
  }

  final completer = Completer<RazorpayCheckoutResult>();
  final w = web.window as JSObject;

  void onSuccess(JSAny? raw) {
    try {
      final resp = jsonDecode((raw! as JSString).toDart) as Map<String, dynamic>;
      completer.complete(RazorpayCheckoutResult(
        paymentId: resp['razorpay_payment_id'] as String?,
        orderId: resp['razorpay_order_id'] as String?,
        signature: resp['razorpay_signature'] as String?,
      ));
    } catch (_) {
      completer
          .complete(const RazorpayCheckoutResult(error: 'Invalid payment response'));
    }
  }

  void onDismiss() =>
      completer.complete(const RazorpayCheckoutResult(error: 'Payment cancelled'));

  void onFailure(JSAny? raw) => completer.complete(RazorpayCheckoutResult(
      error: raw is JSString ? raw.toDart : 'Payment failed'));

  w.setProperty('__rzpOnSuccess'.toJS, onSuccess.toJS);
  w.setProperty('__rzpOnDismiss'.toJS, onDismiss.toJS);
  w.setProperty('__rzpOnFailure'.toJS, onFailure.toJS);

  w.callMethod('__rzpCheckoutOpen'.toJS, jsonEncode(options).toJS);

  return completer.future;
}
