import 'package:flutter_test/flutter_test.dart';
import 'package:cafeteria_frontend/utils/cart_calculations.dart';

/// Student 5: Saurov - Cart Calculation Testing (Flutter Test)
/// Tests for lib/utils/cart_calculations.dart (type handling and calculations)
void main() {
  group('Cart Calculations (Student 5 - Flutter Test)', () {
    
    test('String price parsing - prices as strings are correctly parsed', () {
      final items = [
        {'id': 1, 'name': 'Burger', 'price': '100.0', 'qty': 2}
      ];
      
      final total = CartCalculations.calculateTotal(items);
      
      expect(total, equals(200.0));
    });

    test('Number price parsing - prices as numbers work correctly', () {
      final items = [
        {'id': 1, 'name': 'Fries', 'price': 50.0, 'qty': 3}
      ];
      
      final total = CartCalculations.calculateTotal(items);
      
      expect(total, equals(150.0));
    });

    test('Mixed format handling - both string and number prices together', () {
      final items = [
        {'id': 1, 'name': 'Coffee', 'price': '25.50', 'qty': 2}, // String
        {'id': 2, 'name': 'Burger', 'price': 100.0, 'qty': 1}    // Number
      ];
      
      final total = CartCalculations.calculateTotal(items);
      
      // 25.50 * 2 + 100.0 * 1 = 51.0 + 100.0 = 151.0
      expect(total, equals(151.0));
    });

    test('Zero quantity handling - items with qty=0 contribute 0 to total', () {
      final items = [
        {'id': 1, 'name': 'Burger', 'price': 100.0, 'qty': 0},
        {'id': 2, 'name': 'Fries', 'price': 50.0, 'qty': 2}
      ];
      
      final total = CartCalculations.calculateTotal(items);
      
      // 100 * 0 + 50 * 2 = 0 + 100 = 100
      expect(total, equals(100.0));
    });
  });
}
