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
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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
    if (loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (tokenData == null) {
      return Scaffold(
        body: Center(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load token',
            message: 'Check your connection and try again.',
            action: AppButton(
              label: 'Retry',
              expand: false,
              onPressed: () {
                setState(() => loading = true);
                _fetchToken();
              },
            ),
          ),
        ),
      );
    }

    final token = tokenData!['token_number'];
    final status = tokenData!['status'];
    final wait = tokenData!['estimated_wait_minutes'] ?? 0;

    // Status Logic
    String statusMessage = "Waiting for confirmation";
    String chefNote = "Order sent to kitchen.";
    double progress = 0.3;

    if (status == 'PENDING') {
      statusMessage = "Order Placed";
    } else if (status == 'ARRIVED') {
      statusMessage = "Preparing your food";
      chefNote = "Chef is fulfilling your order!";
      progress = 0.6;
    } else if (status == 'SERVED') {
      statusMessage = "Order Ready / Completed";
      chefNote = "Order served. Enjoy!";
      progress = 1.0;
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Order Status")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                // Live Updates Badge
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 8, color: AppColors.error),
                            SizedBox(width: AppSpacing.sm),
                            Text("LIVE UPDATES",
                                style: TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                    letterSpacing: 1.0)),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: AppSpacing.xl),

                // Token Number
                Text("ORDER TOKEN NUMBER",
                    style: AppTextStyles.caption.copyWith(
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  token,
                  style: AppTextStyles.display.copyWith(fontSize: 64, height: 1.0),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Status Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(statusMessage, style: AppTextStyles.heading),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Text("~ $wait mins",
                                style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: AppColors.surfaceAlt,
                          color: AppColors.primary,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.soup_kitchen_outlined,
                                color: AppColors.warning, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                chefNote,
                                style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // QR Code
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Text("Scan at Pickup Counter",
                          style: AppTextStyles.heading),
                      const SizedBox(height: AppSpacing.md),
                      QrImageView(
                        data: token,
                        size: 180,
                        backgroundColor: AppColors.surface,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text("Valid for today only",
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Bottom Order Summary
      bottomNavigationBar: SafeArea(
        child: InkWell(
          onTap: () => _showBillDetails(context),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: const Icon(Icons.receipt_long_outlined,
                      color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("View Bill Details",
                          style: AppTextStyles.bodyStrong),
                      Text(
                        "${_getOrderSummaryText()} • ₹${tokenData!['order']['total_amount'] ?? '0'}",
                        style: AppTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_up,
                    color: AppColors.textMuted),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      backgroundColor: AppColors.surface,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text("Bill Details", style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.md),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.sm),

              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    String name = item['menu_item_name'] ?? (item['menu_item'] != null ? item['menu_item']['name'] : "Item");

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(AppRadii.sm),
                              ),
                              child: Text("${item['quantity']}x",
                                  style: AppTextStyles.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary)),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(name, style: AppTextStyles.body),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: AppSpacing.sm),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Grand Total", style: AppTextStyles.heading),
                  Text("₹$total",
                      style: AppTextStyles.heading.copyWith(
                          color: AppColors.primary, fontSize: 20)),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Close',
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
