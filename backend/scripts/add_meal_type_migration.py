"""
Migration Script v2: Convert meal_type from TEXT enum to TEXT[] array for multi-select.
Also tags items with realistic multiple meal types (e.g. Ghee Roast → BREAKFAST+DINNER).

Run ONCE:
  python scripts/add_meal_type_migration.py
"""

import asyncio
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlalchemy import text
from app.database import AsyncSessionLocal

# ─── Item → Meal Types (can have multiple) ──────────────────────────────────
# Priority: most specific match wins. Items not matched → ALL_DAY for SNACKS/BEVERAGES, LUNCH for MAIN_COURSE
ITEM_MEAL_TYPES: dict[str, list[str]] = {
    # Explicit multi-type assignments
    "ghee roast":          ["BREAKFAST", "DINNER"],
    "masala roast":        ["BREAKFAST", "LUNCH"],
    "plain roast":         ["BREAKFAST", "LUNCH"],
    "chettinadu roast":    ["LUNCH", "DINNER"],
    "chicken pizza":       ["DINNER"],
    "butter naan":         ["LUNCH", "DINNER"],
    "naan":                ["LUNCH", "DINNER"],
    "butter rotti":        ["BREAKFAST", "LUNCH"],
    "rotti":               ["BREAKFAST", "LUNCH"],
    "parotta":             ["LUNCH", "DINNER"],
    "chicken fried rice":  ["LUNCH", "DINNER"],
    "egg fried rice":      ["LUNCH", "DINNER"],
    "fried rice":          ["LUNCH", "DINNER"],
    "tandoori chicken":    ["LUNCH", "DINNER"],
    "chicken 65":          ["LUNCH", "DINNER"],
    "chicken curry":       ["LUNCH", "DINNER"],
    "fish curry":          ["LUNCH", "DINNER"],
    "channa masala":       ["LUNCH", "DINNER"],
    "green peas masala":   ["LUNCH", "DINNER"],
    "chicken sandwich":    ["BREAKFAST", "LUNCH"],
    "veg sandwich":        ["BREAKFAST", "LUNCH"],
    "single omlette":      ["BREAKFAST"],
    "double omlette":      ["BREAKFAST"],
    "boiled egg":          ["BREAKFAST"],
    "egg roast":           ["BREAKFAST", "LUNCH"],
    "egg roast gravy":     ["LUNCH"],
}

# Keyword-based fallbacks
BREAKFAST_KEYWORDS = [
    "coffee", "tea", "hot milk", "badam milk", "pista milk",
    "milo", "horlicks", "bournvita", "cream bun", "choco",
    "idli", "dosa", "upma", "pongal", "sambar", "vada", "oats",
    "poha", "sheera",
]

LUNCH_KEYWORDS = [
    "biryani", "pulao", "meals", "thali",
]


async def run_migration():
    async with AsyncSessionLocal() as db:
        print("🔧 Step 1: Converting meal_type column to TEXT[]...")
        try:
            # Drop old enum column and add new array column
            await db.execute(text("""
                ALTER TABLE menu_items
                DROP COLUMN IF EXISTS meal_type;
            """))
            await db.execute(text("""
                ALTER TABLE menu_items
                ADD COLUMN IF NOT EXISTS meal_types TEXT[] NOT NULL DEFAULT ARRAY['ALL_DAY'];
            """))
            await db.commit()
            print("✅ Column converted to TEXT[]")
        except Exception as e:
            await db.rollback()
            print(f"⚠️ Column step: {e}")

        # Fetch all items
        result = await db.execute(text("SELECT id, name, category FROM menu_items"))
        items = result.fetchall()
        print(f"\n📋 Tagging {len(items)} menu items with multi-select meal types...")

        for item_id, name, category in items:
            name_lower = name.lower().strip()
            meal_types = None

            # Check exact name map first
            for key, types in ITEM_MEAL_TYPES.items():
                if key in name_lower:
                    meal_types = types
                    break

            if meal_types is None:
                # Keyword fallback
                if category in ("SNACKS", "BEVERAGES"):
                    meal_types = ["ALL_DAY"]
                elif any(kw in name_lower for kw in BREAKFAST_KEYWORDS):
                    meal_types = ["BREAKFAST", "ALL_DAY"]
                elif any(kw in name_lower for kw in LUNCH_KEYWORDS):
                    meal_types = ["LUNCH", "DINNER"]
                else:
                    # Default MAIN_COURSE → lunch
                    meal_types = ["LUNCH"]

            await db.execute(
                text("UPDATE menu_items SET meal_types = :mt WHERE id = :id"),
                {"mt": meal_types, "id": item_id}
            )
            print(f"  → {meal_types}  {name}")

        await db.commit()
        print("\n✅ Multi-type migration complete!")


if __name__ == "__main__":
    asyncio.run(run_migration())
