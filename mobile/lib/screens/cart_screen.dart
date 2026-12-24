/// Shopping cart and payment checkout screen.
///
/// Displays the selected items with quantity controls, computes the total
/// amount, and integrates Razorpay for payment processing. On successful
/// payment, creates the order via [ApiService] and navigates to
/// [TokenScreen] to display the generated pickup token.
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../services/api_service.dart';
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
  late Razorpay _razorpay;
  bool isOrdering = false;
  int? _currentOrderId; // Store locally for callback

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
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

      // Open Razorpay
      var options = {
        'key': 'rzp_test_SKLgphdsr3mz1t', // Your Razorpay Test Key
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

      _razorpay.open(options);
      
    } catch (e) {
      if (e.toString().contains("active order")) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF8B0037), size: 48),
            title: const Text("Hold on!", style: TextStyle(fontWeight: FontWeight.bold)),
            content: const Text(
              "In the spirit of fairness, you can only place a new order after picking up your current one.\n\nPlease collect your food first! 🍔",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Got it", style: TextStyle(color: Color(0xFF8B0037), fontWeight: FontWeight.bold)),
              )
            ],
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
      setState(() => isOrdering = false);
    }
  }

  // 2. Success Handler
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final paymentId = response.paymentId;
      if (_currentOrderId == null) {
        throw Exception("Order ID lost during payment flow");
      }
      
      await ApiService.payOrder(_currentOrderId!, paymentId!);
      
      if (mounted) {
         Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => TokenScreen(orderId: _currentOrderId!)),
          (route) => route.isFirst,
        );
      }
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
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Your Cart", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              itemCount: widget.cartItems.length,
              itemBuilder: (context, index) {
                final item = widget.cartItems[index];
                dynamic rawPrice = item['price'];
                double price = (rawPrice is String) ? double.tryParse(rawPrice) ?? 0.0 : (rawPrice as num).toDouble();
                int qty = item['qty'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                    ],
                    border: Border.all(color: Colors.grey.withOpacity(0.1))
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F5), 
                          borderRadius: BorderRadius.circular(12)
                        ),
                        child: const Icon(Icons.fastfood, color: Color(0xFF8B0037), size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['name'], 
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF1F2937))
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "$qty portion(s)", 
                              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)
                            ),
                          ],
                        ),
                      ),
                      Text(
                        "₹${(price * qty).toStringAsFixed(2)}", 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF111827))
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          
          // Bill Details
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 30, offset: const Offset(0, -5))
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Bill Summary", 
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: Color(0xFF111827))
                  ),
                  const SizedBox(height: 20),
                  
                  // Number of People Info (read-only)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.people, color: Color(0xFF8B0037), size: 18),
                        const SizedBox(width: 10),
                        Text(
                          "Booking for ${widget.numberOfPeople} ${widget.numberOfPeople == 1 ? 'person' : 'people'}",
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF1F2937))
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Item Total", style: TextStyle(color: Color(0xFF6B7280), fontSize: 15)),
                      Text("₹${total.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Taxes & Charges", style: TextStyle(color: Color(0xFF6B7280), fontSize: 15)),
                      Text("₹0.00", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 15)),
                    ],
                  ),
                  Divider(height: 40, color: Colors.grey.withOpacity(0.2)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Payable", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                      Text(
                        "₹${total.toStringAsFixed(2)}", 
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF8B0037))
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: isOrdering ? null : _startPaymentFlow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B0037), 
                        foregroundColor: Colors.white,
                        elevation: 10,
                        shadowColor: const Color(0xFF8B0037).withOpacity(0.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      child: isOrdering 
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) 
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("PAY TO PROCEED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.0)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 20)
                            ],
                          ),
                    ),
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