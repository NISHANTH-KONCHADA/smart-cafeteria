/// Shopping cart and payment checkout screen.
///
/// Displays the selected items with quantity controls, computes the total
/// amount, and integrates Razorpay for payment processing. On successful
/// payment, creates the order via [ApiService] and navigates to
/// [TokenScreen] to display the generated pickup token.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';
import '../services/razorpay_checkout.dart';
import 'login_screen.dart';
import 'token_screen.dart';
import '../utils/cart_calculations.dart';

class CartScreen extends StatefulWidget {
  final int slotId;
  final String date;
  final List<dynamic> cartItems;
  final int numberOfPeople;

  const CartScreen({super.key, required this.slotId, required this.date, required this.cartItems, required this.numberOfPeople});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Razorpay? _razorpay; // null on web — checkout.js is used instead
  bool isOrdering = false;
  int? _currentOrderId; // Store locally for callback
  String? _razorpayOrderId; // Razorpay order ID for signature verification

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _razorpay = Razorpay();
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    }
  }

  @override
  void dispose() {
    _razorpay?.clear();
    super.dispose();
  }

  // Calculate Total
  double get total {
    return CartCalculations.calculateTotal(widget.cartItems);
  }

  // 1. Create Order & Open Razorpay
  Future<void> _startPaymentFlow() async {
    setState(() => isOrdering = true);

    try {
      // Create Base Order (Pending)
      List<Map<String, dynamic>> apiItems = widget.cartItems.map((e) => {
        "menu_item_id": e['id'],
        "quantity": e['qty']
      }).toList();

      final orderRes = await ApiService.createOrder(widget.slotId, apiItems, numberOfPeople: widget.numberOfPeople);
      int orderId = orderRes['id'];
      setState(() => _currentOrderId = orderId); // FIX: Store ID for callback

      // Create a Razorpay order server-side so the payment can be
      // signature-verified by the backend.
      final paymentOrder = await ApiService.createPaymentOrder(orderId);
      _razorpayOrderId = paymentOrder['id'] as String;
      final razorpayKey = paymentOrder['key'] as String?;
      if (razorpayKey == null || razorpayKey.isEmpty) {
        throw Exception('Payment gateway is not configured.');
      }

      // Open Razorpay
      var options = {
        'key': razorpayKey,
        'order_id': _razorpayOrderId,
        'amount': (total * 100).toInt(), // Paies
        'name': 'Smart Cafeteria',
        'description': 'Order #$orderId',
        'timeout': 300,
        'prefill': {
          'contact': '9876543210',
          'email': 'student@amrita.edu'
        },
        'notes': {
          'order_id': orderId
        }
      };

      // Open Razorpay — checkout.js modal on web, native sheet on mobile
      if (kIsWeb) {
        await _openWebCheckout(options);
      } else {
        _razorpay!.open(options);
      }

    } on DemoModeException catch (e) {
      if (!mounted) return;
      setState(() => isOrdering = false);
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.explore_outlined,
            color: AppColors.primary,
            size: 36,
          ),
          title: const Text('Demo Mode'),
          content: Text(e.message, textAlign: TextAlign.center),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Keep exploring'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await ApiService.logout();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text('Sign in'),
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      );
      return;
    } on SessionExpiredException catch (e) {
      await ApiService.logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      return;
    } catch (e) {
      if (e.toString().contains("active order")) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.privacy_tip_outlined,
                color: AppColors.primary, size: 40),
            title: const Text("Hold on!"),
            content: const Text(
              "In the spirit of fairness, you can only place a new order after picking up your current one.\n\nPlease collect your food first!",
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Got it"),
              )
            ],
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.lg)),
          ),
        );
      } else {
        final msg = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
      setState(() => isOrdering = false);
    }
  }

  /// Sends the verified payment triple to the backend and navigates to
  /// the token screen. Shared by the mobile plugin callback and the web
  /// checkout result.
  Future<void> _confirmPayment(
      String paymentId, String razorpayOrderId, String signature) async {
    await ApiService.payOrder(_currentOrderId!, paymentId, razorpayOrderId,
        signature);

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) => TokenScreen(orderId: _currentOrderId!)),
        (route) => route.isFirst,
      );
    }
  }

  /// Web-only checkout via Razorpay checkout.js.
  Future<void> _openWebCheckout(Map<String, dynamic> options) async {
    final result = await openRazorpayCheckout(options);
    if (!mounted) return;

    if (result.isSuccess) {
      try {
        await _confirmPayment(
            result.paymentId!, result.orderId!, result.signature!);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Payment Confirmation Failed: $e")));
        setState(() => isOrdering = false);
      }
      return;
    }

    // Cancelled or failed — release the pending order's stock/slot
    if (_currentOrderId != null) {
      await ApiService.cancelOrder(_currentOrderId!);
      _currentOrderId = null;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.error ?? 'Payment cancelled')));
    setState(() => isOrdering = false);
  }

  // 2. Success Handler
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final paymentId = response.paymentId;
      final razorpayOrderId = response.orderId ?? _razorpayOrderId;
      final signature = response.signature;
      if (_currentOrderId == null || razorpayOrderId == null || signature == null) {
        throw Exception("Payment response missing order details");
      }

      await _confirmPayment(paymentId!, razorpayOrderId, signature);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Payment Confirmation Failed: $e")));
      }
    } finally {
      if (mounted) setState(() => isOrdering = false);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Payment Failed: ${response.message}")));

      // Cancel the pending order to free up slot
      if (_currentOrderId != null) {
        await ApiService.cancelOrder(_currentOrderId!);
        _currentOrderId = null;
      }

      setState(() => isOrdering = false);
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    // External wallet selected
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Your Cart")),
      body: Column(
        children: [
          Expanded(
            child: widget.cartItems.isEmpty
                ? const EmptyState(
                    icon: Icons.shopping_cart_outlined,
                    title: 'Your cart is empty',
                    message: 'Add some items from the menu to get started.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: widget.cartItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = widget.cartItems[index];
                      dynamic rawPrice = item['price'];
                      double price = (rawPrice is String) ? double.tryParse(rawPrice) ?? 0.0 : (rawPrice as num).toDouble();
                      int qty = item['qty'];

                      return AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                              child: const Icon(Icons.restaurant,
                                  color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'],
                                    style: AppTextStyles.bodyStrong,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "$qty portion(s)",
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              "₹${(price * qty).toStringAsFixed(2)}",
                              style: AppTextStyles.heading.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Bill Details
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Bill Summary", style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.md),

                  // Number of People Info (read-only)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.people_outline,
                            color: AppColors.primary, size: 18),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            "Booking for ${widget.numberOfPeople} ${widget.numberOfPeople == 1 ? 'person' : 'people'}",
                            style: AppTextStyles.bodyStrong,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Item Total", style: AppTextStyles.body),
                      Text("₹${total.toStringAsFixed(2)}",
                          style: AppTextStyles.bodyStrong),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Taxes & Charges", style: AppTextStyles.body),
                      Text("₹0.00",
                          style: AppTextStyles.bodyStrong.copyWith(
                              color: AppColors.success)),
                    ],
                  ),
                  const Divider(height: AppSpacing.xl, color: AppColors.border),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Total Payable", style: AppTextStyles.heading),
                      Text(
                        "₹${total.toStringAsFixed(2)}",
                        style: AppTextStyles.display.copyWith(
                          fontSize: 26,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Pay ₹${total.toStringAsFixed(2)}',
                    icon: Icons.arrow_forward,
                    isLoading: isOrdering,
                    onPressed: isOrdering ? null : _startPaymentFlow,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
