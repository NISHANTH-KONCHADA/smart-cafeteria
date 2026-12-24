class CartCalculations {
  /// Calculates the total price of items in the cart.
  /// 
  /// [items] can be a List of Maps (from CartScreen) or MenuItems with 'qty'.
  /// Each item must have 'price' (String/double) and 'qty' (int).
  static double calculateTotal(List<dynamic> items) {
    double sum = 0;
    for (var item in items) {
      dynamic rawPrice = item['price'];
      double price = (rawPrice is String) ? double.tryParse(rawPrice) ?? 0.0 : (rawPrice as num).toDouble();
      
      // Handle 'qty' (CartScreen) or 'quantity' (API) keys if mixed, but usually 'qty' in cart
      int quantity = item['qty'] ?? item['quantity'] ?? 0;
      
      sum += price * quantity;
    }
    return sum;
  }
}
