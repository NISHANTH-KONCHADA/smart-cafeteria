
import asyncio
import sys
import os

# Put app in path
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlalchemy import text
from app.database import engine

async def reset_db():
    print("⚠️  WARNING: This will delete ALL operational data (Orders, Tokens, Menu, Slots).")
    print("ℹ️  Admin and Student accounts will be PRESERVED.")
    
    if "--force" in sys.argv:
        print("⚡ Force mode enabled. Skipping confirmation.")
    else:
        confirm = input("Are you sure? (Type 'yes' to confirm): ")
        if confirm != "yes":
            print("❌ Aborted.")
            return

    async with engine.begin() as conn:
        print("🗑️  Cleaning up tables...")
        
        # Disable foreign key checks momentarily to avoid ordering issues (SQLite/Postgres specific)
        # For Postgres, we can just TRUNCATE with CASCADE
        
        # Order matters due to Foreign Keys!
        # 1. Active Queue (references Tokens)
        await conn.execute(text("TRUNCATE TABLE active_queue CASCADE;"))
        print("✅ Cleared Active Queue")

        # 2. Tokens (references Orders)
        await conn.execute(text("TRUNCATE TABLE tokens CASCADE;"))
        print("✅ Cleared Tokens")
        
        # 3. Order Items (references Orders, MenuItems)
        await conn.execute(text("TRUNCATE TABLE order_items CASCADE;"))
        print("✅ Cleared Order Items")

        # 4. Orders (references Slots, Students)
        await conn.execute(text("TRUNCATE TABLE orders CASCADE;"))
        print("✅ Cleared Orders")

        # 5. Slots
        await conn.execute(text("TRUNCATE TABLE slots CASCADE;"))
        print("✅ Cleared Slots")

        # 6. Menu Items
        await conn.execute(text("TRUNCATE TABLE menu_items CASCADE;"))
        print("✅ Cleared Menu Items")

    print("\n🎉 Database Reset Complete! (Auth tables preserved)")

if __name__ == "__main__":
    if sys.platform == 'win32':
        asyncio.set_event_loop_policy(asyncio.WindowsSelectorEventLoopPolicy())
    asyncio.run(reset_db())
