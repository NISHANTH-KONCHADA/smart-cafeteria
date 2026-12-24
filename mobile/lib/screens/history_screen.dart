/// Order history screen displaying past and active orders.
///
/// Fetches the student's order list via [ApiService.getMyOrders], sorts them
/// by date descending, and groups them by month. Each order card shows
/// status (Completed, Confirmed, Pending), item thumbnails, and total
/// amount. Supports quick-reorder and navigating to [TokenScreen] for
/// active orders.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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
      appBar: AppBar(
        title: const Text("Order History"),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => isLoading = true);
              _loadHistory();
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : orders.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders yet',
                  message: 'Your past orders will show up here.',
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _loadHistory,
                  child: ListView.builder(
                    // Padding to clear the floating bottom nav
                    padding: const EdgeInsets.only(
                        bottom: 140, left: AppSpacing.md,
                        right: AppSpacing.md, top: AppSpacing.sm),
                    itemCount: groupedOrders.length,
                    itemBuilder: (context, index) {
                      String monthKey = groupedOrders.keys.elementAt(index);
                      List<dynamic> monthOrders = groupedOrders[monthKey]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                                bottom: AppSpacing.sm,
                                left: AppSpacing.xs),
                            child: Text(
                              monthKey,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          ...monthOrders
                              .map((order) => _buildOrderCard(order))
                              .toList(),
                        ],
                      );
                    },
                  ),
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

    // Item Title Suffix
    String titleSuffix = totalItems > 1 ? " + ${totalItems - 1} more" : "";

    // Status chip
    String chipStatus;
    if (status == 'SERVED' || status == 'COMPLETED') {
      chipStatus = 'COMPLETED';
    } else if (status == 'PAID') {
      chipStatus = 'CONFIRMED';
    } else if (status == 'CANCELLED') {
      chipStatus = 'CANCELLED';
    } else {
      chipStatus = 'PENDING';
    }

    // Total Amount
    dynamic rawTotal = order['total_amount'];
    double total = (rawTotal is String) ? double.tryParse(rawTotal) ?? 0.0 : (rawTotal as num).toDouble();

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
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
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "#ORD-${order['id']}",
                    style: AppTextStyles.heading,
                  ),
                ],
              ),
              StatusChip(chipStatus),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Main Content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Image.network(
                  _getImageUrl(mainItemName),
                  width: 64, height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 64, height: 64,
                    color: AppColors.surfaceAlt,
                    child: const Icon(Icons.restaurant_outlined,
                        color: AppColors.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mainItemName + titleSuffix,
                      style: AppTextStyles.bodyStrong,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitleText,
                      style: AppTextStyles.caption.copyWith(fontStyle: FontStyle.italic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppSpacing.sm),

              // Price
              Text(
                "₹${total.toStringAsFixed(2)}",
                style: AppTextStyles.heading.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Action Button
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: 'View Details',
              variant: AppButtonVariant.outline,
              expand: true,
              onPressed: () {
                 // Navigate to Details/Token if PAID
                 if (status == 'PAID' || status == 'SERVED' || status == 'COMPLETED') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => TokenScreen(orderId: order['id'])));
                 } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Order is $chipStatus")));
                 }
              },
            ),
          ),
        ],
      ),
    );
  }
}
