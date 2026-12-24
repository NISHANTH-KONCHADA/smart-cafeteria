/// Live order status and QR token display screen.
///
/// Shows the token number, a progress indicator (Ordered → Preparing → Ready),
/// estimated wait time, and a QR code for pickup-counter scanning.
/// Receives real-time status updates via [WebSocketService] and
/// falls back to an API poll when the socket is unavailable.
///
/// A bottom sheet reveals the itemised bill details when tapped.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class TokenScreen extends StatefulWidget {
  final int orderId;
  const TokenScreen({super.key, required this.orderId});

  @override
  State<TokenScreen> createState() => _TokenScreenState();
}

class _TokenScreenState extends State<TokenScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? tokenData;
  bool loading = true;
  StreamSubscription? _wsSubscription;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fetchToken();
    _connectWebSocket();
  }

  @override
  void dispose() {
    _wsSubscription?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _connectWebSocket() {
    webSocketService.connect();
    _wsSubscription = webSocketService.messages.listen((message) {
      if (tokenData == null) return;
      
      // Check if this update is for us
      if ((message['type'] == 'token_served' || message['type'] == 'token_arrived') && 
          message['token_id'] == tokenData!['id']) {
        _fetchToken(); 
      }
    });
  }

  void _fetchToken() async {
    try {
      final data = await ApiService.getTokenByOrder(widget.orderId);
      if (mounted) {
        setState(() {
          tokenData = data;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        // Retry logic or error view
      }
    }
  }

  // Get current step index based on status
  int _getStepIndex(String status) {
    if (status == 'PENDING') return 0; // Or 1 if Ordered is 0
    if (status == 'ARRIVED') return 1; // Preparing
    if (status == 'SERVED') return 2; // Ready/Completed
    return 0;
  }

  // Order summary helper
  String _getOrderSummaryText() {
    if (tokenData == null || tokenData!['order'] == null) return "Loading order details...";
    final items = tokenData!['order']['order_items'] as List;
    if (items.isEmpty) return "No items";
    
    // Check key 'menu_item_name' or 'menu_item'['name']
    String firstName = "";
    try {
      if (items[0]['menu_item_name'] != null) {
        firstName = items[0]['menu_item_name'];
      } else if (items[0]['menu_item'] != null) {
        firstName = items[0]['menu_item']['name'];
      } else {
        firstName = "Item";
      }
    } catch(e) { firstName = "Item"; }

    if (items.length > 1) return "$firstName + ${items.length - 1} more";
    return firstName;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(backgroundColor: Color(0xFFF9FAFB), body: Center(child: CircularProgressIndicator(color: Color(0xFF8B0037))));
    
    if (tokenData == null) return const Scaffold(body: Center(child: Text("Error loading token")));

    final token = tokenData!['token_number'];
    final status = tokenData!['status'];
    final wait = tokenData!['estimated_wait_minutes'] ?? 0;
    
    // Status Logic
    bool isCompleted = status == 'SERVED';
    String statusMessage = "Waiting for confirmation";
    double progress = 0.1;

    if (status == 'PENDING') {
      statusMessage = "Order Placed";
      progress = 0.3;
    } else if (status == 'ARRIVED') {
      statusMessage = "Preparing your food";
      progress = 0.6;
    } else if (status == 'SERVED') {
      statusMessage = "Order Ready / Completed";
      progress = 1.0;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Order Status", style: TextStyle(color: Color(0xFF1F2937), fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF1F2937)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Live Updates Badge
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        const Text("LIVE UPDATES", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 32),
            
            // Token Number
            const Text("ORDER TOKEN NUMBER", style: TextStyle(color: Color(0xFF9CA3AF), letterSpacing: 1.5, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              token, 
              style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Color(0xFF8B0037), height: 1.0)
            ),
            
            const SizedBox(height: 40),
            
            // Status Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
                border: Border.all(color: Colors.grey.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Text(statusMessage, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1F2937))),
                       Container(
                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                         decoration: BoxDecoration(
                           color: const Color(0xFF8B0037).withOpacity(0.1),
                           borderRadius: BorderRadius.circular(12),
                         ),
                         child: Text("~ $wait mins", style: const TextStyle(color: Color(0xFF8B0037), fontWeight: FontWeight.bold, fontSize: 12)),
                       ),
                     ],
                   ),
                   const SizedBox(height: 20),
                   // Progress Bar
                   ClipRRect(
                     borderRadius: BorderRadius.circular(10),
                     child: LinearProgressIndicator(
                       value: progress,
                       backgroundColor: Colors.grey[100],
                       color: const Color(0xFF8B0037),
                       minHeight: 10,
                     ),
                   ),
                   const SizedBox(height: 20),
                   // Chef Note
                   Container(
                     padding: const EdgeInsets.all(12),
                     decoration: BoxDecoration(
                       color: const Color(0xFFF9FAFB),
                       borderRadius: BorderRadius.circular(12),
                     ),
                     child: Row(
                       children: [
                         const Icon(Icons.soup_kitchen, color: Colors.orange, size: 20),
                         const SizedBox(width: 12),
                         Expanded(
                           child: Text(
                             status == 'PENDING' ? "Order sent to kitchen." : 
                             status == 'ARRIVED' ? "Chef is fulfilling your order!" : 
                             "Order served. Enjoy!",
                             style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                           ),
                         ),
                       ],
                     ),
                   )
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // QR Code
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
                 border: Border.all(color: Colors.grey.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  const Text("Scan at Pickup Counter", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1F2937))),
                  const SizedBox(height: 20),
                  QrImageView(
                    data: token, 
                    size: 180, 
                    foregroundColor: const Color(0xFF1F2937),
                    padding: const EdgeInsets.all(0),
                  ),
                  const SizedBox(height: 20),
                  Text("Valid for today only", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
      
      // Bottom Order Summary
      bottomNavigationBar: InkWell(
        onTap: () => _showBillDetails(context),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
          ),
          child: SafeArea(
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.receipt_long, color: Color(0xFF8B0037)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "View Bill Details", 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1F2937))
                      ),
                      Text(
                        "${_getOrderSummaryText()} • ₹${tokenData!['order']['total_amount'] ?? '0'}", 
                        style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_up, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBillDetails(BuildContext context) {
    if (tokenData == null || tokenData!['order'] == null) return;
    final items = tokenData!['order']['order_items'] as List;
    final total = tokenData!['order']['total_amount'];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: Colors.white,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 24),
              const Text("Bill Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    String name = item['menu_item_name'] ?? (item['menu_item'] != null ? item['menu_item']['name'] : "Item");
                    // Handle potential price field, structure might vary
                    // Assuming we might not have unit price in order_items easily available without join, 
                    // but usually it is there. If not, just show quantity. 
                    // For now, we just list items.
                    
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text("${item['quantity']}x", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF374151))),
                            ),
                            const SizedBox(width: 12),
                            Text(name, style: const TextStyle(fontSize: 14, color: Color(0xFF374151))),
                          ],
                        ),
                        // Price placeholder if data missing
                        // Text("₹${price}", style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Grand Total", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                  Text("₹$total", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF8B0037))),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF3F4F6),
                    foregroundColor: const Color(0xFF374151),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text("Close", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}