import asyncio
from sqlalchemy import select
from app.database import engine
from app.models.models import Student

async def list_students():
    try:
        async with engine.connect() as conn:
            result = await conn.execute(select(Student.email, Student.id))
            students = result.all()
            print("Registered Students:")
            for email, sid in students:
                print(f"ID: {sid}, Email: {email}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    asyncio.run(list_students())
