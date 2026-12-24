from typing import List, Dict

class MenuCategory:
    # Mirroring the Enum logic from models.py as a string or enum
    # Assuming string input for simplicity in utility or imported Enum
    MAIN_COURSE = "MAIN_COURSE"
    SNACKS = "SNACKS"
    BEVERAGES = "BEVERAGES"

def get_dining_duration_for_items(items: List[dict]) -> int:
    """
    Calculates the dining duration using prioritized category weighting.
    
    Logic:
    - Main Course: 30 mins (Highest Priority)
    - Snacks: 10 mins
    - Beverages: 5 mins
    - Uses the MAXIMUM duration specific to the most time-consuming item type.
    
    Args:
        items: List of dicts with 'category' key.
        
    Returns:
        int: Duration in minutes (default 5).
    """
    max_duration = 0
    for item in items:
        cat = item.get('category')
        duration = 0
        if cat == MenuCategory.MAIN_COURSE:
            duration = 30
        elif cat == MenuCategory.SNACKS:
            duration = 10
        elif cat == MenuCategory.BEVERAGES:
            duration = 5
        
        if duration > max_duration:
            max_duration = duration
            
    return max(5, max_duration)
