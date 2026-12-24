"""
Student 3: Aadesh - Payment Logic Property Testing (hypothesis)
Property-based tests for app.utils.calculations (order total properties)
"""

import pytest
from hypothesis import given, strategies as st
from decimal import Decimal
from app.utils.calculations import calculate_order_total

class TestOrderProperties:
    """Property-based tests for order calculations"""
    
    @given(st.lists(
        st.fixed_dictionaries({
            "price": st.floats(min_value=0, max_value=1000),
            "quantity": st.integers(min_value=0, max_value=100)
        }),
        min_size=1,
        max_size=10
    ))
    def test_order_total_non_negative_property(self, items):
        """Property: Order total should always be >= 0"""
        total = calculate_order_total(items)
        assert total >= Decimal("0.00"), f"Total {total} should be non-negative"
    
    @given(st.lists(
        st.fixed_dictionaries({
            "price": st.floats(min_value=0, max_value=100),
            "quantity": st.integers(min_value=1, max_value=10)
        }),
        min_size=2,
        max_size=5
    ))
    def test_order_total_linearity(self, items):
        """Property: Total of all items should equal sum of individual items"""
        # Calculate total in batch
        batch_total = calculate_order_total(items)
        
        # Calculate sum of individual items
        individual_sum = sum(
            calculate_order_total([item]) for item in items
        )
        
        # They should be equal (within floating point tolerance)
        assert abs(batch_total - individual_sum) < Decimal("0.01"), \
            f"Batch total {batch_total} != Individual sum {individual_sum}"
    
    def test_empty_order_returns_zero(self):
        """Property: Empty order list should return 0.00"""
        items = []
        total = calculate_order_total(items)
        
        assert total == Decimal("0.00")
