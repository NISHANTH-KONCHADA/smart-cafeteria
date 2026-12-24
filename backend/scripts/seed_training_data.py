
import asyncio
import sys
import os
import random
from datetime import date, datetime, timedelta, time

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlalchemy.ext.asyncio import AsyncSession
from app.database import engine, AsyncSessionLocal
from app.models.models import MenuItem, Slot, Order, OrderItem, Token, MenuCategory, OrderStatus, TokenStatus, OrderType

# --- CONFIG ---
DAYS_BACK = 7
SLOTS_PER_DAY = 5
ORDERS_PER_SLOT_MIN = 2  # Reduced for stability for now
ORDERS_PER_SLOT_MAX = 5

MENU_ITEMS_DATA = [
    {"name": "Veg Puff", "price": 20, "category": MenuCategory.SNACKS},
    {"name": "Chicken Puff", "price": 30, "category": MenuCategory.SNACKS},
    {"name": "Samosa", "price": 15, "category": MenuCategory.SNACKS},
    {"name": "Tea", "price": 10, "category": MenuCategory.BEVERAGES},
    {"name": "Coffee", "price": 15, "category": MenuCategory.BEVERAGES},
    {"name": "Cold Coffee", "price": 40, "category": MenuCategory.BEVERAGES},
    {"name": "Veg Meals", "price": 80, "category": MenuCategory.MAIN_COURSE},
    {"name": "Chicken Biryani", "price": 120, "category": MenuCategory.MAIN_COURSE},
    {"name": "Fried Rice", "price": 90, "category": MenuCategory.MAIN_COURSE},
]

async def seed_data():
    print("🌱 Starting Seed Script...")
    async with AsyncSessionLocal() as session:
        print("🌱 Seeding Menu Items...")
        menu_items = []
        for item_data in MENU_ITEMS_DATA:
            item = MenuItem(**item_data, description=f"Delicious {item_data['name']}", quantity=100)
            session.add(item)
            menu_items.append(item)
        await session.flush()
        print(f"✅ Added {len(menu_items)} Menu Items")

        print("🌱 Seeding Past 7 Days Data...")
        today = date.today()
        
        total_orders = 0
        
        for i in range(DAYS_BACK):
            current_date = today - timedelta(days=i)
            print(f"   Processing {current_date}...")
            
            for hour in range(10, 10 + SLOTS_PER_DAY):
                start_time = time(hour, 0)
                end_time = time(hour + 1, 0)
                
                slot = Slot(
                    date=current_date,
                    start_time=start_time,
                    end_time=end_time,
                    capacity=50
                )
                session.add(slot)
                await session.flush()
                
                num_orders = random.randint(ORDERS_PER_SLOT_MIN, ORDERS_PER_SLOT_MAX)
                
                for _ in range(num_orders):
                    # Create Order
                    order = Order(
                        slot_id=slot.id,
                        total_amount=100, # Simplified
                        status=OrderStatus.COMPLETED,
                        order_type=random.choice([OrderType.ONLINE, OrderType.WALK_IN]),
                        payment_id=f"PAY-{int(datetime.now().timestamp())}-{random.randint(100000, 999999)}",
                        created_at=datetime.combine(current_date, start_time)
                    )
                    session.add(order)
                    await session.flush()
                    
                    # Create Order Item (Simplified)
                    oi = OrderItem(
                        order_id=order.id,
                        menu_item_id=menu_items[0].id, # Just pick first one for simplicity
                        quantity=1,
                        price_at_order=menu_items[0].price,
                        is_served=True
                    )
                    session.add(oi)
                    
                    # Create Token
                    # Unique ID: T-{timestamp}-{random}
                    unique_token = f"T-{int(datetime.now().timestamp())}-{random.randint(100000, 999999)}"
                    
                    token = Token(
                        token_number=unique_token,
                        order_id=order.id,
                        status=TokenStatus.SERVED,
                        arrival_time=datetime.combine(current_date, start_time) + timedelta(minutes=10),
                        served_time=datetime.combine(current_date, start_time) + timedelta(minutes=30),
                        created_at=datetime.combine(current_date, start_time),
                        dining_duration=30
                    )
                    session.add(token)
                    total_orders += 1
        
        try:
            await session.commit()
            print(f"\n🎉 Seeding Complete! Created {total_orders} orders.")
        except Exception as e:
            print(f"❌ Error during commit: {e}")
            await session.rollback()

if __name__ == "__main__":
    if sys.platform == 'win32':
        asyncio.set_event_loop_policy(asyncio.WindowsSelectorEventLoopPolicy())
    asyncio.run(seed_data())
