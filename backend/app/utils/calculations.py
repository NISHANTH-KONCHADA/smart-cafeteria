from decimal import Decimal
from typing import List, Dict

def calculate_order_total(items: List[Dict[str, any]]) -> Decimal:
    """
    Calculates the total amount with high precision for financial integrity.
    
    Args:
        items: List of dictionaries with 'price' (Decimal/float) and 'quantity' (int).
        
    Returns:
        Decimal: Total price.
    """
    total = sum(Decimal(str(item['price'])) * item['quantity'] for item in items)
    return max(Decimal("0.00"), total)
