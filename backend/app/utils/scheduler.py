from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime, time, timedelta, date
from app.database import AsyncSessionLocal
from app.models.models import Slot
import asyncio

# Global Scheduler Instance
scheduler = AsyncIOScheduler()

async def generate_slots_for_date(target_date: date):
    """
    Generates 30-minute slots for the given date from 7:30 AM to 8:00 PM.
    Prevents duplicates by checking existence before insertion.
    """
    print(f"[Scheduler] Checking slots for {target_date}...")
    
    async with AsyncSessionLocal() as db:
        # Define Time Range: 07:30 to 19:30 (Last slot starts at 19:30, ends 20:00)
        start_time = time(7, 30)
        end_time_limit = time(19, 30) # Start time of the last slot
        
        # Convert to datetime for iteration
        current_dt = datetime.combine(target_date, start_time)
        end_dt = datetime.combine(target_date, end_time_limit)
        
        slots_created = 0
        
        while current_dt <= end_dt:
            slot_start = current_dt.time()
            # Calculate end time (Start + 30 mins)
            slot_end_dt = current_dt + timedelta(minutes=30)
            slot_end = slot_end_dt.time()
            
            # 1. Check if slot exists (Idempotency)
            # We explicitly check db for (date, start_time) to avoid duplicates
            existing_slot = await db.execute(
                select(Slot).where(
                    Slot.date == target_date,
                    Slot.start_time == slot_start
                )
            )
            if existing_slot.scalars().first():
                # Slot exists, skip
                current_dt = slot_end_dt
                continue
            
            # 2. Create Slot
            new_slot = Slot(
                start_time=slot_start,
                end_time=slot_end,
                date=target_date,
                capacity=100  # Default Capacity
            )
            db.add(new_slot)
            slots_created += 1
            
            # Move to next slot
            current_dt = slot_end_dt
        
        if slots_created > 0:
            await db.commit()
            print(f"[Scheduler] Created {slots_created} slots for {target_date}.")
        else:
            print(f"[Scheduler] Slots for {target_date} already exist.")

async def daily_slot_job():
    """
    Job to run at midnight. Generates slots for the NEXT day.
    Example: On Feb 9th 00:00, generate for Feb 10th.
    """
    # Logic: D (Today) -> Generate for D+1 (Tomorrow) -> Or User requirement D-1 generates D?
    # User: "Slots for 10th Feb generated at 12:00 AM on 9th Feb"
    # So if Today is 9th Feb (00:00), we generate for 10th Feb.
    # Target = Today + 1 Day
    today = datetime.now().date()
    target_date = today + timedelta(days=1)
    await generate_slots_for_date(target_date)

def start_scheduler():
    """
    Starts the AsyncIOScheduler with the daily job.
    """
    # 1. Add Daily Job (Midnight)
    scheduler.add_job(
        daily_slot_job, 
        CronTrigger(hour=0, minute=0), # 12:00 AM
        id="daily_slot_generation",
        replace_existing=True
    )
    
    # 2. Startup Check: Run immediately for Tomorrow (in case missed)
    # We use add_job with output to not block startup
    scheduler.add_job(
        daily_slot_job,
        id="startup_check_tomorrow",
        replace_existing=True
    )
    
    scheduler.start()
    print("[Scheduler] Started. Daily job scheduled for 00:00.")
