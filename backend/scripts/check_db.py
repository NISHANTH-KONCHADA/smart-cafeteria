import asyncio
from sqlalchemy import text
from app.database import engine

async def check():
    try:
        async with engine.connect() as conn:
            # Check column existence
            res = await conn.execute(text("SELECT column_name FROM information_schema.columns WHERE table_name='students' AND column_name='profile_image'"))
            column = res.scalar()
            if column:
                print("Column 'profile_image' EXISTS")
            else:
                print("Column 'profile_image' MISSING")
    except Exception as e:
        print(f"Error checking DB: {e}")

if __name__ == "__main__":
    asyncio.run(check())
