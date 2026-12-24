from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from datetime import date, datetime, timedelta, timezone
from typing import List, Tuple

from app.models.models import Slot, Order, OrderStatus


async def get_available_slots(db: AsyncSession, target_date: date):
    """
    Retrieve available slots for a given date with their remaining capacity.

    Args:
        db (AsyncSession): The database session.
        target_date (date): The date to check for available slots.

    Returns:
        List[Tuple[Slot, int]]: A list of tuples containing the Slot object and its remaining capacity.
    """
    result = await db.execute(
        select(Slot).where(Slot.date == target_date).order_by(Slot.start_time)
    )
    slots = result.scalars().all()

    
    # Filter Logic: Hide slots that start within the next 20 minutes (Advance Booking Buffer)
    # Example: If now is 4:41 PM, a 5:00 PM slot (starts in 19 mins) should be HIDDEN.
    # Current Time + 20 mins < Slot Start Time  --> SHOW
    
    # Use IST (UTC+5:30) for consistency
    ist_offset = timezone(timedelta(hours=5, minutes=30))
    now_ist = datetime.now(ist_offset)
    
    # Check if we are viewing "today"
    is_today = (target_date == now_ist.date())
    
    # Buffer time: Slots must start AFTER this time to be visible
    booking_threshold = now_ist + timedelta(minutes=20)

    slots_with_capacity = []
    for slot in slots:
        # Time Filter
        if is_today:
            # Combine to get aware datetime for slot start
            slot_dt = datetime.combine(slot.date, slot.start_time).replace(tzinfo=ist_offset)
            
            # Logic: If slot starts BEFORE the threshold (Now + 20m), mark as closed (0 capacity)
            # Example: At 4:00, threshold is 4:20. A 4:20 slot will be SHOWN and OPEN.
            # A 4:10 slot will be shown as Closed (Sold Out).
            if slot_dt < booking_threshold:
                slots_with_capacity.append((slot, 0))
                continue

        count_result = await db.execute(
            select(func.sum(Order.number_of_people)).where(
                Order.slot_id == slot.id,
                Order.status.in_([OrderStatus.PENDING, OrderStatus.PAID])
            )
        )
        current_load = count_result.scalar() or 0
        remaining = slot.capacity - current_load
        slots_with_capacity.append((slot, remaining))

    return slots_with_capacity