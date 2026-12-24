
import asyncio
import sys
import os
from decimal import Decimal

# Put app in path
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlalchemy import text
from app.database import engine
from app.models.models import MenuItem, MenuCategory
from sqlalchemy.orm import sessionmaker

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

new_menu = [
    # Main Course
    {"name": "Chicken 65", "price": 200.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chicken Fried Rice", "price": 160.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Butter Naan", "price": 50.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Butter Rotti", "price": 30.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chicken Pizza", "price": 230.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Naan", "price": 45.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Rotti", "price": 25.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Tandoori Chicken Full", "price": 500.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Tandoori Chicken Half", "price": 260.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Tandoori Chicken Quatar", "price": 145.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Boiled Egg", "price": 10.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chettinadu Roast", "price": 60.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chicken Sandwich", "price": 140.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Double Omlette", "price": 30.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Egg Roast", "price": 60.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Ghee Roast", "price": 60.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Masala Roast", "price": 65.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Parotta (1)", "price": 15.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Plain Roast", "price": 45.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Single Omlette", "price": 15.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Veg sandwich", "price": 50.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Channa Masala", "price": 45.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chicken Curry", "price": 120.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Egg Roast Gravy", "price": 65.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Fish Curry", "price": 60.00, "category": MenuCategory.MAIN_COURSE},
    {"name": "Green Peas Masala", "price": 45.00, "category": MenuCategory.MAIN_COURSE},

    # Snacks
    {"name": "Brownie", "price": 20.00, "category": MenuCategory.SNACKS},
    {"name": "Choco Pastry", "price": 20.00, "category": MenuCategory.SNACKS},
    {"name": "Choco Roll", "price": 25.00, "category": MenuCategory.SNACKS},
    {"name": "Cookies", "price": 25.00, "category": MenuCategory.SNACKS},
    {"name": "Cool Ice Cake", "price": 8.00, "category": MenuCategory.SNACKS},
    {"name": "Cream Bun", "price": 75.00, "category": MenuCategory.SNACKS},
    {"name": "Honey Cake", "price": 20.00, "category": MenuCategory.SNACKS},
    {"name": "Sweet Roll", "price": 20.00, "category": MenuCategory.SNACKS},
    {"name": "Viva Roll", "price": 20.00, "category": MenuCategory.SNACKS},

    # Beverages
    {"name": "Hot Milk", "price": 12.00, "category": MenuCategory.BEVERAGES},
    {"name": "Tata Coffee", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Tata Tea", "price": 10.00, "category": MenuCategory.BEVERAGES},
    {"name": "Badam Milk", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Butter Milk", "price": 15.00, "category": MenuCategory.BEVERAGES},
    {"name": "Grape Juice", "price": 40.00, "category": MenuCategory.BEVERAGES},
    {"name": "Lime Juice", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Mango Juice", "price": 40.00, "category": MenuCategory.BEVERAGES},
    {"name": "Mixed Fruit Juice", "price": 50.00, "category": MenuCategory.BEVERAGES},
    {"name": "Musk Melon Juice", "price": 30.00, "category": MenuCategory.BEVERAGES},
    {"name": "Papaya Juice", "price": 30.00, "category": MenuCategory.BEVERAGES},
    {"name": "Paper Boat Coconut Water", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Pista Milk", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Rose Milk", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Water Melon", "price": 25.00, "category": MenuCategory.BEVERAGES},
    {"name": "Baskin Robbins Butter Scotch", "price": 80.00, "category": MenuCategory.BEVERAGES},
    {"name": "Baskin Robbins Chocolate", "price": 85.00, "category": MenuCategory.BEVERAGES},
    {"name": "Black Current Cone", "price": 40.00, "category": MenuCategory.BEVERAGES},
    {"name": "Butterscotch Cone", "price": 40.00, "category": MenuCategory.BEVERAGES},
    {"name": "Choco Fudge Cake Baskin Robbins", "price": 85.00, "category": MenuCategory.BEVERAGES},
    {"name": "Chocobar Stick", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Cookies N Cream Baskin Robbins", "price": 85.00, "category": MenuCategory.BEVERAGES},
    {"name": "Hazelnut Baskin Robbins (Stick)", "price": 80.00, "category": MenuCategory.BEVERAGES},
    {"name": "Pall ice", "price": 25.00, "category": MenuCategory.BEVERAGES},
    {"name": "Strawberry Cone", "price": 20.00, "category": MenuCategory.BEVERAGES},
    {"name": "Triple Chocolate", "price": 30.00, "category": MenuCategory.BEVERAGES},
    {"name": "Triplebar Stick", "price": 80.00, "category": MenuCategory.BEVERAGES},
]

async def update_menu():
    print("🚀 Starting menu update...")
    
    async with engine.begin() as conn:
        print("🗑️  Clearing existing menu items...")
        # We need to use CASCADE if there are references, but let's try TRUNCATE first
        # Since reset_db used TRUNCATE with CASCADE, we'll do the same.
        await conn.execute(text("TRUNCATE TABLE order_items CASCADE;"))
        await conn.execute(text("TRUNCATE TABLE menu_items CASCADE;"))
        print("✅ Menu cleared.")

        print("📦 Inserting new menu items...")
        for item in new_menu:
            # We don't have descriptions for these, just names and prices
            await conn.execute(
                text("INSERT INTO menu_items (name, price, category, is_available, quantity) VALUES (:name, :price, :category, :is_available, :quantity)"),
                {
                    "name": item["name"],
                    "price": Decimal(str(item["price"])),
                    "category": item["category"].value,
                    "is_available": True,
                    "quantity": 100 # Default quantity
                }
            )
        
    print(f"\n🎉 Successfully added {len(new_menu)} menu items!")

if __name__ == "__main__":
    if sys.platform == 'win32':
        asyncio.set_event_loop_policy(asyncio.WindowsSelectorEventLoopPolicy())
    asyncio.run(update_menu())
