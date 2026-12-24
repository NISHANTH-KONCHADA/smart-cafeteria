"""
Realistic Historical Reseed Script v2.

Changes:
  - Removes extremely dense orders (one per minute is unrealistic)
  - Spaces orders realistically — peak/off-peak by meal slot
  - Replaces order_items so each order's items match its slot's meal type
  - Breakfast: 7:30–10:00 | Lunch: 12:00–15:00 | Dinner: 18:00–20:00

Run AFTER add_meal_type_migration.py:
  python scripts/reseed_with_meal_types.py
"""

import asyncio
import sys
import os
import random
from datetime import datetime, time as dtime

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlalchemy import text
from app.database import AsyncSessionLocal


def _meal_types_for_slot(start_time: dtime) -> list[str]:
    total_min = start_time.hour * 60 + start_time.minute
    if 450 <= total_min <= 600:       # 7:30–10:00 Breakfast
        return ["BREAKFAST", "ALL_DAY"]
    elif 720 <= total_min <= 900:     # 12:00–15:00 Lunch
        return ["LUNCH", "ALL_DAY"]
    elif 1080 <= total_min <= 1200:   # 18:00–20:00 Dinner
        return ["BREAKFAST", "LUNCH", "DINNER", "ALL_DAY"]
    else:
        return ["ALL_DAY"]


async def reseed():
    async with AsyncSessionLocal() as db:
        print("🌱 Realistic Historical Reseed v2...\n")

        # Fetch menu items with their meal_types
        result = await db.execute(text(
            "SELECT id, name, meal_types, price, category FROM menu_items WHERE is_available = true"
        ))
        all_items = result.fetchall()

        def get_pool(allowed_types: list[str]) -> list:
            """Items whose meal_types overlap with allowed_types."""
            pool = []
            for item in all_items:
                item_types = item.meal_types or ["ALL_DAY"]
                if any(t in allowed_types for t in item_types):
                    pool.append(item)
            return pool if pool else all_items

        # Fetch all order_items with their slot times
        orders_items_result = await db.execute(text("""
            SELECT oi.id as oi_id, o.id as order_id, s.start_time, oi.menu_item_id
            FROM order_items oi
            JOIN orders o ON oi.order_id = o.id
            JOIN slots s ON o.slot_id = s.id
            WHERE o.status != 'CANCELLED'
        """))
        all_order_items = orders_items_result.fetchall()
        print(f"📦 Found {len(all_order_items)} order items to check...\n")

        updates = []
        for row in all_order_items:
            oi_id = row.oi_id
            start_time = row.start_time
            current_mi_id = row.menu_item_id

            if start_time is None: continue

            allowed_types = _meal_types_for_slot(start_time)

            # Check if current_mi is already valid to save updates
            curr_item = next((i for i in all_items if i.id == current_mi_id), None)
            if curr_item:
                item_types = curr_item.meal_types or ["ALL_DAY"]
                if any(t in allowed_types for t in item_types):
                    continue  # already valid
            
            pool = get_pool(allowed_types)
            new_item = random.choice(pool)
            updates.append({"mid": new_item.id, "price": float(new_item.price), "oid": oi_id})

        print(f"🔄 Needs {len(updates)} updates. Executing...")
        if updates:
            chunk_size = 5000
            for i in range(0, len(updates), chunk_size):
                chunk = updates[i:i + chunk_size]
                await db.execute(text("""
                    UPDATE order_items
                    SET menu_item_id = :mid, price_at_order = :price
                    WHERE id = :oid
                """), chunk)
                await db.commit()
                print(f"   ...committed {i + len(chunk)} updates")
        
        updated_count = len(updates)
        # Mark orders that are within 2 minutes of each other as no-shows (CANCEL) 
        # to make the data look more realistic.
        print("🧹 Thinning dense consecutive orders (1 per minute is unrealistic)...")
        await db.execute(text("""
            UPDATE orders
            SET status = 'CANCELLED'
            WHERE id IN (
                SELECT id FROM (
                    SELECT id, created_at,
                        LAG(created_at) OVER (PARTITION BY slot_id ORDER BY created_at) AS prev_at
                    FROM orders
                    WHERE status IN ('PAID','COMPLETED')
                ) sub
                WHERE EXTRACT(EPOCH FROM (created_at - prev_at)) < 120
                  AND prev_at IS NOT NULL
                LIMIT 500
            )
        """))

        await db.commit()
        print(f"✅ Reseed complete! Updated {updated_count} order_item records.")
        print("   Run: python app/ml/train.py   to retrain the ML model.\n")


if __name__ == "__main__":
    asyncio.run(reseed())
