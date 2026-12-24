/// Order history screen displaying past and active orders.
///
/// Fetches the student's order list via [ApiService.getMyOrders], sorts them
/// by date descending, and groups them by month. Each order card shows
/// status (Completed, Confirmed, Pending), item thumbnails, and total
/// amount. Supports quick-reorder and navigating to [TokenScreen] for
/// active orders.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'token_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> orders = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final data = await ApiService.getMyOrders();
    // Sort by date descending
    data.sort((a, b) {
      DateTime dateA = DateTime.parse(a['created_at']);
      DateTime dateB = DateTime.parse(b['created_at']);
      return dateB.compareTo(dateA);
    });
    
    if (mounted) setState(() {
      orders = data;
      isLoading = false;
    });
  }
  
  // Helper to group orders by "Month Year"
  Map<String, List<dynamic>> get groupedOrders {
    Map<String, List<dynamic>> groups = {};
    for (var order in orders) {
      DateTime date = DateTime.parse(order['created_at']);
      String key = DateFormat('MMMM yyyy').format(date).toUpperCase();
      if (!groups.containsKey(key)) {
        groups[key] = [];
      }
      groups[key]!.add(order);
    }
    return groups;
  }

  String _getImageUrl(String name) {
    name = (name).toLowerCase();
    if (name.contains('samosa')) return "https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&q=80&w=200";
    if (name.contains('puff')) return "https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?auto=format&fit=crop&q=80&w=200";
    if (name.contains('sandwich')) return "https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&q=80&w=200";
    if (name.contains('dosa')) return "https://images.unsplash.com/photo-1589301760014-d929f1ee9d6e?auto=format&fit=crop&q=80&w=200";
    if (name.contains('meals') || name.contains('thali')) return "https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&q=80&w=200";
    if (name.contains('rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&q=80&w=200";
    if (name.contains('coffee')) return "https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&q=80&w=200";
    if (name.contains('tea')) return "https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&q=80&w=200";
    return "https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&q=80&w=200";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F5), // background-light
      appBar: AppBar(
        title: const Text(
          "Order History",
          style: TextStyle(color: Color(0xFF800000), fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: Colors.white.withOpacity(0.8), // Glass-ish
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false, // Custom back button usually, but here main nav handles it
        // If this is a tab, we probably don't need a back button in AppBar if using persistent nav
        // But design shows one. We'll leave it simple for now or adding a leading icon if not root.
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF800000).withOpacity(0.05)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
            ),
            child: IconButton(
              icon: const Icon(Icons.filter_list, color: Color(0xFF800000), size: 20),
              onPressed: () {},
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF800000)))
          : orders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text("No orders found", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  // Crucial padding fix: 140 bottom to clear the floating nav
                  padding: const EdgeInsets.only(bottom: 140, left: 16, right: 16, top: 16),
                  itemCount: groupedOrders.length,
                  itemBuilder: (context, index) {
                    String monthKey = groupedOrders.keys.elementAt(index);
                    List<dynamic> monthOrders = groupedOrders[monthKey]!;
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 12, left: 4),
                          child: Text(
                            monthKey,
                            style: TextStyle(
                              color: const Color(0xFF800000).withOpacity(0.6),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        ...monthOrders.map((order) => _buildOrderCard(order)).toList(),
                      ],
                    );
                  },
                ),
    );
  }

  Widget _buildOrderCard(dynamic order) {
    // Parsing Data
    final status = order['status'];
    final DateTime createdAt = DateTime.parse(order['created_at']);
    final formattedDate = DateFormat('dd MMM yyyy • hh:mm a').format(createdAt);
    
    // Items
    List<dynamic> items = order['order_items'] ?? [];
    String mainItemName = "Unknown Item";
    int totalItems = items.length;
    
    if (items.isNotEmpty) {
      mainItemName = items[0]['menu_item_name'] ?? 
                     (items[0]['menu_item'] != null ? items[0]['menu_item']['name'] : "Item");
    }

    // Subtitle construction
    List<String> subItems = [];
    for(var item in items) {
       String name = item['menu_item_name'] ?? (item['menu_item'] != null ? item['menu_item']['name'] : "Item");
       subItems.add("${item['quantity']}x $name");
    }
    String subtitleText = subItems.take(2).join(", ");
    if (subItems.length > 2) subtitleText += ", ...";
    if (subtitleText.isEmpty && totalItems > 1) subtitleText = "+ ${totalItems - 1} more items";

    // Item Title Suffix
    String titleSuffix = totalItems > 1 ? " + ${totalItems - 1} more" : "";

    // Status Styling
    Color statusColor;
    Color statusBgColor;
    String statusText = status;

    if (status == 'SERVED' || status == 'COMPLETED') {
      statusColor = Colors.green[700]!;
      statusBgColor = Colors.green[100]!;
      statusText = "COMPLETED";
    } else if (status == 'PAID') {
      statusColor = Colors.blue[700]!;
      statusBgColor = Colors.blue[100]!;
      statusText = "CONFIRMED";
    } else if (status == 'CANCELLED') {
      statusColor = Colors.red[700]!;
      statusBgColor = Colors.red[100]!;
      statusText = "CANCELLED";
    } else {
      statusColor = Colors.orange[800]!;
      statusBgColor = Colors.orange[100]!;
      statusText = "PAYMENT PENDING";
    }

    // Total Amount
    dynamic rawTotal = order['total_amount'];
    double total = (rawTotal is String) ? double.tryParse(rawTotal) ?? 0.0 : (rawTotal as num).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20), // 2xl
        border: Border.all(color: const Color(0xFF800000).withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        children: [
          // Header: Date & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formattedDate,
                    style: TextStyle(color: const Color(0xFF800000).withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "#ORD-${order['id']}",
                    style: const TextStyle(color: Color(0xFF1F2937), fontWeight: FontWeight.bold, fontSize: 16), // Dark headings
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),

          // Main Content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: NetworkImage(_getImageUrl(mainItemName)),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mainItemName + titleSuffix,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1F2937)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitleText,
                      style: const TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              
              const SizedBox(width: 8),
              
              // Price
              Text(
                "₹${total.toStringAsFixed(2)}",
                style: const TextStyle(
                  color: Color(0xFFD4AF37), // Accent Gold
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Action Button
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                     // Navigate to Details/Token if PAID
                     if (status == 'PAID' || status == 'SERVED') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => TokenScreen(orderId: order['id'])));
                     } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Order is $statusText")));
                     }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1F2937),
                    side: BorderSide(color: const Color(0xFF800000).withOpacity(0.2)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text("View Details"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}