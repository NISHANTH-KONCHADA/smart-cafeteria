/// Menu browsing and item selection screen.
///
/// Displays categorised food items (Snacks, Main Course, Beverages) in a
/// grid layout filtered by the selected slot's meal period. Supports a
/// view-only mode (no slot selected) for casual browsing and a shopping
/// cart mode with add/remove quantity controls when a slot is active.
/// Polls the backend every 5 seconds for stock updates.
///
/// Navigates to [CartScreen] when the user proceeds to checkout.
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'cart_screen.dart';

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

  bool get isViewOnly => widget.slotId == null;

  @override
  void initState() {
    super.initState();
    _fetchMenu();
    // Poll for updates
    Future.delayed(Duration.zero, () {
      Stream.periodic(const Duration(seconds: 5)).listen((_) {
        if (mounted) _fetchMenu(silent: true);
      });
    });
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
      print(e);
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Amrita Canteen",
          style: TextStyle(
            color: Color(0xFF800000), // Primary Maroon
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF181010)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFF800000)),
            onPressed: () {}, // Search Search
          ),
        ],
      ),
      body: Column(
        children: [
          // Categories
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = category == selectedCategory;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedCategory = category;
                      _filterItems();
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF800000) : const Color(0xFFF8F5F5), // Maroon vs Light Grey/Pink
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected 
                          ? null 
                          : Border.all(color: const Color(0xFFE5E7EB)), // Soft border for unselected
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      category,
                      style: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF800000),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF800000)))
                : filteredItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.fastfood_outlined, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text("No items in $selectedCategory", style: TextStyle(color: Colors.grey[500])),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.65, // Increased height for safe layout
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          return _buildItemCard(item);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: (!isViewOnly && cart.isNotEmpty)
          ? FloatingActionButton(
              onPressed: () {
                // Navigate to Cart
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
              },
              backgroundColor: const Color(0xFF800000),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.shopping_cart_outlined, color: Colors.white),
                  if (_cartCount > 0)
                    Positioned(
                      top: -8,
                      right: -8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.orange, // Badge color
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          "$_cartCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildItemCard(dynamic item) {
    final price = (item['price'] is String) ? double.tryParse(item['price']) : item['price'].toDouble();
    final qty = cart[item['id']] ?? 0;
    final isAvailable = (item['quantity'] ?? 0) > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // white
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Section
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: Image.network(
                    _getImageUrl(item['name']),
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[200],
                      alignment: Alignment.center,
                      child: const Icon(Icons.restaurant, color: Colors.grey),
                    ),
                  ),
                ),
                if (!isAvailable)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      "SOLD OUT",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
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
              padding: const EdgeInsets.all(12),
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
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "₹$price",
                        style: const TextStyle(
                          color: Color(0xFF800000), // Maroon Price
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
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
                            child: Container(
                              padding: const EdgeInsets.all(6), // Small circle button
                              decoration: const BoxDecoration(
                                color: Color(0xFF800000),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.add, color: Colors.white, size: 20),
                            ),
                          )
                        : Container(
                            height: 30,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF800000),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 14, color: Colors.white),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 24, minHeight: 30),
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
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 14, color: Colors.white),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 24, minHeight: 30),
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
    );
  }
}
