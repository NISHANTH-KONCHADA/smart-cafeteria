"""
Student 2: Nishnath - Order Calculation Testing (unittest)
Tests for app.utils.calculations module (order total calculation)
"""

import unittest
from decimal import Decimal
from app.utils.calculations import calculate_order_total

class TestOrderCalculations(unittest.TestCase):
    """Test suite for order total calculations"""
    
    def test_single_item_calculation(self):
        """Test order total with a single item"""
        items = [
            {"price": 100.0, "quantity": 1}
        ]
        total = calculate_order_total(items)
        
        self.assertEqual(total, Decimal("100.00"))
        self.assertIsInstance(total, Decimal)
    
    def test_multiple_items_calculation(self):
        """Test order total with multiple items"""
        items = [
            {"price": 50.0, "quantity": 2},  # 100
            {"price": 25.5, "quantity": 3}   # 76.5
        ]
        total = calculate_order_total(items)
        
        expected = Decimal("176.50")
        self.assertEqual(total, expected)
    
    def test_negative_prices_return_zero(self):
        """Test that negative prices result in 0.00 total"""
        items = [
            {"price": -50.0, "quantity": 1},
            {"price": -25.0, "quantity": 2}
        ]
        total = calculate_order_total(items)
        
        # Function should return max(0, total), so negative totals become 0
        self.assertEqual(total, Decimal("0.00"))
        self.assertGreaterEqual(total, Decimal("0.00"))

if __name__ == "__main__":
    unittest.main()
