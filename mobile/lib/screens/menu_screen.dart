/// Menu browsing and item selection screen.
///
/// Displays categorised food items (Snacks, Main Course, Beverages) in a
/// grid layout filtered by the selected slot's meal period. Supports a
/// view-only mode (no slot selected) for casual browsing and a shopping
/// cart mode with add/remove quantity controls when a slot is active.
/// Polls the backend every 5 seconds for stock updates.
///
/// Navigates to [CartScreen] when the user proceeds to checkout.
import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';
import 'cart_screen.dart';
import 'slot_selection_screen.dart';

class MenuScreen extends StatefulWidget {
  final int? slotId;
  final String? slotName;
  final String? slotStartTime; // HH:MM:SS from backend
  final String? date;
  final int? numberOfPeople;

  const MenuScreen({
    super.key,
    this.slotId,
    this.slotName,
    this.slotStartTime,
    this.date,
    this.numberOfPeople
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  List<dynamic> allMenuItems = [];
  List<dynamic> filteredItems = [];
  Map<int, int> cart = {}; // ItemID -> Quantity
  bool isLoading = true;
  String selectedCategory = "Snacks"; // Default category

  final List<String> categories = ["Snacks", "Main", "Beverages"];
  Timer? _pollingTimer;

  bool get isViewOnly => widget.slotId == null;

  @override
  void initState() {
    super.initState();
    _fetchMenu();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _fetchMenu(silent: true);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchMenu({bool silent = false}) async {
    try {
      // Pass the slot's start_time so the backend filters by meal type
      final items = await ApiService.getMenuForSlot(slotStartTime: widget.slotStartTime);
      if (mounted) {
        setState(() {
          allMenuItems = items;
          _filterItems();
          if (!silent) isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('$e');
      if (mounted && !silent) setState(() => isLoading = false);
    }
  }

  void _filterItems() {
    setState(() {
      filteredItems = allMenuItems.where((item) {
        return _getCategoryLabel(item['category'] ?? 'SNACKS') == selectedCategory;
      }).toList();
    });
  }

  // Map DB category enum to display category
  String _getCategoryLabel(String dbCategory) {
    switch (dbCategory.toUpperCase()) {
      case 'MAIN_COURSE': return 'Main';
      case 'BEVERAGES': return 'Beverages';
      default: return 'Snacks';
    }
  }

  // Helper to get image URL or fallback (Using Unsplash for now as placeholders if no URL)
  String _getImageUrl(String name) {
    name = name.toLowerCase();
    // Snacks & Starters
    if (name.contains('samosa')) return "https://images.unsplash.com/photo-1601050690597-df0568f70950?w=200&auto=format&fit=crop";
    if (name.contains('vada')) return "https://images.unsplash.com/photo-1630383249896-424e482df921?w=200&auto=format&fit=crop";
    if (name.contains('puff')) return "https://images.unsplash.com/photo-1604908176997-4317a3e5b9fc?w=200&auto=format&fit=crop";
    if (name.contains('sandwich')) return "https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=200&auto=format&fit=crop";
    if (name.contains('pongal')) return "https://images.unsplash.com/photo-1668236543090-82eba5ee5976?w=200&auto=format&fit=crop";
    if (name.contains('upma')) return "https://images.unsplash.com/photo-1645177628172-a94c1f96debb?w=200&auto=format&fit=crop";
    // South Indian
    if (name.contains('idli')) return "https://images.unsplash.com/photo-1589301760014-d929f1ee9d6e?w=200&auto=format&fit=crop";
    if (name.contains('masala dosa')) return "https://images.unsplash.com/photo-1630383249896-424e482df921?w=200&auto=format&fit=crop";
    if (name.contains('plain dosa') || name.contains('dosa')) return "https://images.unsplash.com/photo-1589301760014-d929f1ee9d6e?w=200&auto=format&fit=crop";
    // Wraps
    if (name.contains('paneer wrap')) return "https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&auto=format&fit=crop";
    if (name.contains('chicken wrap')) return "https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&auto=format&fit=crop";
    if (name.contains('wrap')) return "https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&auto=format&fit=crop";
    // Paratha
    if (name.contains('aloo paratha')) return "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=200&auto=format&fit=crop";
    if (name.contains('paneer paratha')) return "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=200&auto=format&fit=crop";
    if (name.contains('paratha')) return "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=200&auto=format&fit=crop";
    // Main Course
    if (name.contains('chole bhature')) return "https://images.unsplash.com/photo-1626132647523-66b6c4cfbf39?w=200&auto=format&fit=crop";
    if (name.contains('paneer butter masala')) return "https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=200&auto=format&fit=crop";
    if (name.contains('rajma')) return "https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=200&auto=format&fit=crop";
    if (name.contains('meals') || name.contains('thali')) return "https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=200&auto=format&fit=crop";
    // Rice
    if (name.contains('chicken biryani')) return "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=200&auto=format&fit=crop";
    if (name.contains('veg biryani')) return "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=200&auto=format&fit=crop";
    if (name.contains('biryani')) return "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=200&auto=format&fit=crop";
    if (name.contains('lemon rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('curd rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('veg fried rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('paneer fried rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('chicken fried rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('fried rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    if (name.contains('rice')) return "https://images.unsplash.com/photo-1512058564366-18510be2db19?w=200&auto=format&fit=crop";
    // Noodles
    if (name.contains('chicken noodles')) return "https://images.unsplash.com/photo-1585032226651-759b368d7246?w=200&auto=format&fit=crop";
    if (name.contains('veg noodles')) return "https://images.unsplash.com/photo-1585032226651-759b368d7246?w=200&auto=format&fit=crop";
    if (name.contains('noodles')) return "https://images.unsplash.com/photo-1585032226651-759b368d7246?w=200&auto=format&fit=crop";
    // Coffee
    if (name.contains('filter coffee')) return "https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=200&auto=format&fit=crop";
    if (name.contains('cold coffee')) return "https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=200&auto=format&fit=crop";
    if (name.contains('coffee')) return "https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=200&auto=format&fit=crop";
    // Tea
    if (name.contains('tea')) return "https://images.unsplash.com/photo-1544787219-7f47ccb76574?w=200&auto=format&fit=crop";
    // Juices
    if (name.contains('mango juice')) return "https://images.unsplash.com/photo-1622597467836-f3285f2131b8?w=200&auto=format&fit=crop";
    if (name.contains('banana shake')) return "https://images.unsplash.com/photo-1553530666-ba11a7da3888?w=200&auto=format&fit=crop";
    if (name.contains('lassi')) return "https://images.unsplash.com/photo-1571091718767-18b5b1457add?w=200&auto=format&fit=crop";
    if (name.contains('buttermilk')) return "https://images.unsplash.com/photo-1571091718767-18b5b1457add?w=200&auto=format&fit=crop";
    if (name.contains('fresh lime') || name.contains('lime soda')) return "https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=200&auto=format&fit=crop";
    // Water
    if (name.contains('water bottle') || name.contains('water')) return "https://images.unsplash.com/photo-1548839140-29a749e1cf4d?w=200&auto=format&fit=crop";
    // Default
    return "https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=200&auto=format&fit=crop";
  }

  int get _cartCount {
    int count = 0;
    cart.forEach((_, qty) => count += qty);
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Cafeteria'),
        actions: [
          if (!isViewOnly)
            IconButton(
              icon: _cartCount > 0
                  ? Badge(
                      label: Text('$_cartCount'),
                      backgroundColor: AppColors.primary,
                      textColor: AppColors.textOnPrimary,
                      child: const Icon(Icons.shopping_cart_outlined),
                    )
                  : const Icon(Icons.shopping_cart_outlined),
              onPressed: _cartCount > 0 ? _openCart : null,
            ),
        ],
      ),
      body: Column(
        children: [
          // View-only notice banner
          if (isViewOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Material(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: InkWell(
                  onTap: _openSlotSelection,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Choose a slot to add items',
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Text(
                          'Choose slot',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Categories
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = category == selectedCategory;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      selectedCategory = category;
                      _filterItems();
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary))
                : filteredItems.isEmpty
                    ? const EmptyState(
                        icon: Icons.restaurant_outlined,
                        title: 'Nothing here yet',
                        message: 'No items in this category right now.',
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _fetchMenu,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.68,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                          ),
                          itemCount: filteredItems.length,
                          itemBuilder: (context, index) {
                            final item = filteredItems[index];
                            return _buildItemCard(item);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSlotSelection() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SlotSelectionScreen()),
    );

    if (result != null && result is Map && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MenuScreen(
            slotId: result['slot']['id'],
            slotName:
                "${result['slot']['start_time']} - ${result['slot']['end_time']}",
            slotStartTime: result['slot_start_time'] as String?,
            date: result['date'],
            numberOfPeople: result['number_of_people'],
          ),
        ),
      );
    }
  }

  void _openCart() {
    List<dynamic> cartItems = [];
    cart.forEach((id, qty) {
      final item = allMenuItems.firstWhere((element) => element['id'] == id);
      cartItems.add({...item, 'qty': qty});
    });
    Navigator.push(context, MaterialPageRoute(builder: (_) => CartScreen(
      slotId: widget.slotId!,
      date: widget.date!,
      cartItems: cartItems,
      numberOfPeople: widget.numberOfPeople!
    )));
  }

  Widget _buildItemCard(dynamic item) {
    final rawPrice = item['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;
    final priceLabel = price == price.roundToDouble()
        ? '₹${price.toInt()}'
        : '₹${price.toStringAsFixed(2)}';
    final qty = cart[item['id']] ?? 0;
    final isAvailable = (item['quantity'] ?? 0) > 0;

    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Section
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    _getImageUrl(item['name']),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppColors.surfaceAlt,
                      alignment: Alignment.center,
                      child: const Icon(Icons.restaurant,
                          color: AppColors.textMuted),
                    ),
                  ),
                  if (!isAvailable)
                    Container(
                      color: Colors.black.withOpacity(0.55),
                      alignment: Alignment.center,
                      child: const Text(
                        "SOLD OUT",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Info Section
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name'],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyStrong,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          priceLabel,
                          style: AppTextStyles.heading.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),

                    // Add Button
                    if (!isViewOnly && isAvailable)
                      Align(
                        alignment: Alignment.bottomRight,
                        child: qty == 0
                            ? InkWell(
                                onTap: () {
                                  setState(() {
                                    cart[item['id']] = 1;
                                  });
                                },
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.add,
                                      color: AppColors.textOnPrimary,
                                      size: 18),
                                ),
                              )
                            : Container(
                                height: 32,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.pill),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove,
                                          size: 16,
                                          color: AppColors.textOnPrimary),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 28, minHeight: 32),
                                      onPressed: () {
                                        setState(() {
                                          if (qty == 1) {
                                            cart.remove(item['id']);
                                          } else {
                                            cart[item['id']] = qty - 1;
                                          }
                                        });
                                      },
                                    ),
                                    Text(
                                      "$qty",
                                      style: const TextStyle(
                                          color: AppColors.textOnPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add,
                                          size: 16,
                                          color: AppColors.textOnPrimary),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 28, minHeight: 32),
                                      onPressed: () {
                                        if (qty < (item['quantity'] ?? 0)) {
                                          setState(() {
                                            cart[item['id']] = qty + 1;
                                          });
                                        }
                                      },
                                    ),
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
      ),
    );
  }
}
