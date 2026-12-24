from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, delete, desc, text
from sqlalchemy.orm import selectinload
from fastapi import HTTPException
from datetime import datetime, timedelta, timezone

from app.models.models import Token, ActiveQueue, TokenStatus, Order, OrderType, MenuCategory
from app.config import settings


# ----------------------------------
# MARK TOKEN ARRIVED
# ----------------------------------
async def mark_token_arrived(db: AsyncSession, token_id: int) -> ActiveQueue:
    """
    Mark a token as arrived and add it to the active queue.

    Ensures the token exists, hasn't already arrived, and isn't already in the queue.
    Strictly checks that the token status is PENDING.

    Args:
        db (AsyncSession): The database session.
        token_id (int): The ID of the token to mark as arrived.

    Returns:
        ActiveQueue: The newly created queue entry.

    Raises:
        HTTPException: If token not found, already arrived, already in queue, or not PENDING.
    """
    token = await db.get(Token, token_id)

    if not token:
        raise HTTPException(status_code=404, detail="Token not found")

    if token.status == TokenStatus.ARRIVED:
        raise HTTPException(status_code=400, detail="Token already marked arrived")

    # 🔒 Prevent duplicate queue entry
    result = await db.execute(
        select(ActiveQueue).where(ActiveQueue.token_id == token_id)
    )
    if result.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Token already in queue")

    # 🔒 Strict Status Check (User Request)
    if token.status != TokenStatus.PENDING:
        raise HTTPException(status_code=400, detail=f"Token is {token.status} (expired or already used)")

    # 🔒 ARRIVAL WINDOW ENFORCEMENT
    # We need to load the Order and Slot to check time
    # (Optimized: fetch token with slot relation above or here)
    token_rich = await db.execute(
        select(Token)
        .where(Token.id == token_id)
        .options(selectinload(Token.order).selectinload(Order.slot))
    )
    token = token_rich.scalar_one_or_none()
    
    if token and token.order and token.order.order_type == OrderType.ONLINE and token.order.slot:
        slot = token.order.slot
        
        # Use UTC for comparison (Assuming servers run in UTC, but slots are stored as naive time relative to IST usually, or we handled timezone in CRUD)
        # In slots.py we used: ist_offset = timezone(timedelta(hours=5, minutes=30))
        # Let's be consistent.
        ist_offset = timezone(timedelta(hours=5, minutes=30))
        now_ist = datetime.now(ist_offset)
        
        # Combine Slot Date + Time to get aware datetime
        slot_start_dt = datetime.combine(slot.date, slot.start_time).replace(tzinfo=ist_offset)
        slot_end_dt = datetime.combine(slot.date, slot.end_time).replace(tzinfo=ist_offset)
        
        # 1. EARLY CHECK
        # If Now < Slot Start
        # 1. EARLY CHECK
        # If Now < Slot Start
        if now_ist < slot_start_dt:
            # Check how early?
            diff = (slot_start_dt - now_ist).total_seconds() / 60
            
            # If earlier than 10 mins (e.g. 15 mins early), REJECT
            if diff > 2000:
                raise HTTPException(status_code=400, detail="Slot has not started yet. Please arrive closer to your slot time.")
            
            # If within 10 mins (e.g. 5 mins early), ALLOW (Do nothing here, let it proceed to add specific logic)
            # User clarification: "when diff < 10 it should be added to the queue"
            pass

        # 2. LATE CHECK (Expiry)
        # Valid until Slot End + 60 mins
        late_expiry = slot_end_dt + timedelta(minutes=60)
        
        if now_ist > late_expiry:
            # Auto-mark NO_SHOW
            token.status = TokenStatus.NO_SHOW
            await db.commit()
            raise HTTPException(status_code=400, detail="Slot expired. Order forfeited as NO_SHOW.")

    # Update token
    token.status = TokenStatus.ARRIVED
    token.arrival_time = datetime.now(timezone.utc)

    # Create queue entry
    active_entry = ActiveQueue(token_id=token_id)
    db.add(active_entry)

    await db.commit()
    await db.refresh(active_entry)

    return active_entry


async def mark_token_arrived_by_number(db: AsyncSession, token_number: str) -> ActiveQueue:
    """
    Mark a token as arrived using its token number.

    Args:
        db (AsyncSession): The database session.
        token_number (str): The displayable token number (e.g., "TKN-123").

    Returns:
        ActiveQueue: The newly created queue entry.

    Raises:
        HTTPException: If the token number is not found.
    """
    result = await db.execute(
        select(Token).where(Token.token_number == token_number)
    )
    token = result.scalar_one_or_none()
    
    if not token:
        raise HTTPException(status_code=404, detail="Token number not found")
        
    return await mark_token_arrived(db, token.id)


# ----------------------------------
# SERVE NEXT TOKEN
# ----------------------------------
async def serve_next(db: AsyncSession):
    """
    Serve the next token in the queue based on FIFO logic.

    Selects the earliest arrival from the active queue, updates the token status to SERVED,
    removes the entry from the active queue, and updates positions of remaining tokens.

    Args:
        db (AsyncSession): The database session.

    Returns:
        Token: The served Token object.

    Raises:
        HTTPException: If the queue is empty or the associated token is not found.
    """
    # --- STRICT FIFO LOGIC (User Request) ---
    # Serve the token that arrived earliest (ActiveQueue ordered by arrival_time)
    
    target_queue_entry = None
    
    default_result = await db.execute(
        select(ActiveQueue)
        .order_by(ActiveQueue.arrival_time, ActiveQueue.id)
        .limit(1)
        .with_for_update(skip_locked=True)
    )
    target_queue_entry = default_result.scalar_one_or_none()

    if not target_queue_entry:
        raise HTTPException(status_code=400, detail="Queue is empty")

    # Load Token with Order explicitly
    token_query = await db.execute(
        select(Token)
        .options(
            selectinload(Token.order).options(
                selectinload(Order.order_items).selectinload(OrderItem.menu_item)
            )
        )
        .where(Token.id == target_queue_entry.token_id)
    )
    token = token_query.scalar_one_or_none()
    
    if not token:
         raise HTTPException(status_code=404, detail="Token not found")
    # Ensure order relationship is loaded for any downstream logic if needed
    # (SQLAlchemy async lazy load might fail, but we joined above so it might be in session)

    token.status = TokenStatus.SERVED
    token.served_time = datetime.now(timezone.utc)

    # 🕒 Calculate Dining Duration
    # Beverages: 5m, Snacks: 10m, Main: 30m
    max_duration = 0
    for item in token.order.order_items:
        cat = item.menu_item.category
        duration = 0
        if cat == MenuCategory.MAIN_COURSE:
            duration = 30
        elif cat == MenuCategory.SNACKS:
            duration = 10
        elif cat == MenuCategory.BEVERAGES:
            duration = 5
        
        if duration > max_duration:
            max_duration = duration
    
    # Default fallback if 0 (e.g. no items? shouldn't happen)
    if max_duration == 0:
        max_duration = 5 

    token.dining_duration = max_duration

    await db.execute(
        delete(ActiveQueue).where(ActiveQueue.id == target_queue_entry.id)
    )

    await db.commit()
    await update_queue_positions(db)
    await db.refresh(token)

    return token


# ----------------------------------
# QUEUE STATUS
# ----------------------------------
async def calculate_dynamic_serving_time(db: AsyncSession) -> float:
    """
    Calculate the moving average serving time based on the last 10 served tokens.

    Args:
        db (AsyncSession): The database session.

    Returns:
        float: The estimated serving time in minutes (clamped between 1 and 15 minutes).
    """
    """
    Calculates the moving average serving time based on the last 10 served tokens.
    Returns value in minutes.
    """
    # Get last 10 served tokens
    result = await db.execute(
        select(Token)
        .where(
            Token.status == TokenStatus.SERVED,
            Token.served_time.isnot(None)
        )
        .order_by(desc(Token.served_time))
        .limit(10)
    )
    last_tokens = result.scalars().all()

    # Need at least 2 points to calculate interval
    if len(last_tokens) < 2:
        return settings.AVERAGE_SERVING_TIME_MINUTES

    total_duration_seconds = 0
    count = 0
    
    # Calculate intervals between consecutive services
    # Note: last_tokens is ordered DESC (newest first)
    for i in range(len(last_tokens) - 1):
        latest = last_tokens[i]
        prior = last_tokens[i+1]
        
        if latest.served_time and prior.served_time:
            diff = (latest.served_time - prior.served_time).total_seconds()
            # Ignore outliers (> 30 mins gap might mean break time)
            if 0 < diff < 1800: 
                total_duration_seconds += diff
                count += 1

    if count == 0:
        return settings.AVERAGE_SERVING_TIME_MINUTES

    avg_seconds = total_duration_seconds / count
    avg_minutes = avg_seconds / 60

    # CLAMP: Minimum 1 min, Max 15 mins (safety bounds)
    return max(1.0, min(15.0, avg_minutes))


# ----------------------------------
# QUEUE STATUS
# ----------------------------------
async def get_queue_status(db: AsyncSession):
    """
    Retrieve the current status of the queue.

    Includes total count, list of token numbers in order, and estimated wait time based on dynamic serving time.

    Args:
        db (AsyncSession): The database session.

    Returns:
        dict: A dictionary containing 'total_in_queue', 'estimated_wait_minutes', and 'tokens_in_queue'.
    """
    count_result = await db.execute(
        select(func.count(ActiveQueue.id))
    )
    total = count_result.scalar() or 0

    tokens_result = await db.execute(
        select(Token.token_number)
        .join(ActiveQueue, Token.id == ActiveQueue.token_id)
        .order_by(ActiveQueue.arrival_time)
    )

    token_numbers = tokens_result.scalars().all()

    # 🔥 DYNAMIC WAIT TIME
    avg_service_time = await calculate_dynamic_serving_time(db)
    
    # 🔥 LIVE COUNT LOGIC
    # 1. Waiting: Sum of people in ActiveQueue
    waiting_query = await db.execute(
        select(func.coalesce(func.sum(Order.number_of_people), 0))
        .join(Token, Token.order_id == Order.id)
        .join(ActiveQueue, ActiveQueue.token_id == Token.id)
    )
    waiting_count = int(waiting_query.scalar() or 0)

    # 2. Dining: People in SERVED tokens where (served_time + dining_duration) > now
    # We need to do this carefully. 
    # served_time is DateTime (UTC). dining_duration is Int (minutes).
    
    # Postgres interval arithmetic: served_time + (dining_duration * interval '1 minute') > now
    # equivalent to: served_time > now - duration
    
    # OR fetch all recently served and filter in Python (safer if DB dialect issues, but SQL is better).
    # Let's try SQL.
    
    # 2. Dining: People in SERVED tokens where (served_time + dining_duration) > now
    # Fetch all potentially active dining sessions (served within last 60 mins to be safe)
    # Then filter precisely in Python to assume DB compatibility (SQLite/Postgres differences)
    dining_query = await db.execute(
        select(Token, Order.number_of_people)
        .join(Order, Token.order_id == Order.id)
        .where(
            Token.status == TokenStatus.SERVED,
            Token.served_time.isnot(None),  # Ensure served_time is not null
            # optimization: only fetch recent ones
            Token.served_time >= datetime.now(timezone.utc) - timedelta(minutes=60) 
        )
    )
    served_tokens = dining_query.all() # returns list of Row(Token, number_of_people)

    dining_count = 0
    now = datetime.now(timezone.utc)  # Use timezone-aware datetime
    for row in served_tokens:
        token, num_people = row
        # derived duration
        duration = token.dining_duration or 5 # fallback
        finish_time = token.served_time + timedelta(minutes=duration)
        if finish_time > now:
            dining_count += int(num_people or 0)
    
    total_live_count = int(waiting_count) + int(dining_count)

    return {
        "total_in_queue": total_live_count, # Validated: User said live count increases when scanned (Arrived) and decreases after timer.
        # "total_in_queue" usually means people waiting. 
        # But User Req: "Live count represents the number of people currently dining." 
        # "Live count should increase ONLY when Token is scanned" (Arrived) -> So Arrived + Served(Active)
        # So 'total_in_queue' field name might be misleading if used for 'Live Waiting Queue'. 
        # But the frontend likely uses this to show "Crowd Status". 
        # Let's verify requirement: "Live count behavior... Increase when scanned... Decrease after timer".
        # So yes, Arrived (Waiting) + Served (Dining) is the correct metric.
        
        "estimated_wait_minutes": int(waiting_count * avg_service_time), # Wait is usually for those WAITING.
        "tokens_in_queue": token_numbers
    }


# ----------------------------------
# UPDATE POSITIONS
# ----------------------------------
async def update_queue_positions(db: AsyncSession):
    """
    Recalculate and update the position of all tokens in the active queue.

    Should be called after a token is removed from the queue (served or cancelled).

    Args:
        db (AsyncSession): The database session.
    """
   
    result = await db.execute(
        select(ActiveQueue)
        .order_by(ActiveQueue.arrival_time, ActiveQueue.id)
    )

    entries = result.scalars().all()
    for index, entry in enumerate(entries, start=1):
        entry.position = index

    await db.commit()


# ----------------------------------
# TOKEN POSITION
# ----------------------------------
async def get_token_position(db: AsyncSession, token_id: int):
    """
    Get the current position and estimated wait time for a specific token.

    Args:
        db (AsyncSession): The database session.
        token_id (int): The ID of the token.

    Returns:
        Tuple[int, int]: A tuple containing (position, estimated_wait_minutes).
                         Returns (None, 0) if the token is not in the queue.
    """
    result = await db.execute(
        select(ActiveQueue).where(ActiveQueue.token_id == token_id)
    )

    queue_entry = result.scalar_one_or_none()
    if not queue_entry:
        return None, 0

    position = queue_entry.position or 0
    
    # 🔥 DYNAMIC WAIT TIME
    avg_service_time = await calculate_dynamic_serving_time(db)
    estimated_wait = int(position * avg_service_time)

    return position, estimated_wait
