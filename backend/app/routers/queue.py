from typing import List, Optional
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, delete
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.crud import queue as crud_queue
from app.schemas.schemas import QueueStatus, QueueStatusResponse, TokenResponse, MenuCategory
from app.websockets.manager import manager
from app.models.models import ActiveQueue, Token, TokenStatus, Order, OrderItem

router = APIRouter(prefix="/queue", tags=["queue"])


@router.get("/pending", response_model=List[TokenResponse])
async def get_pending_tokens(db: AsyncSession = Depends(get_db)):
    """
    Get all tokens that are currently PENDING (Waiting for student arrival).

    Args:
        db (AsyncSession): Database session.

    Returns:
        List[TokenResponse]: List of pending tokens ordered by creation time.
    """
    result = await db.execute(
        select(Token)
        .where(Token.status == TokenStatus.PENDING)
        .order_by(Token.created_at)
        .options(
            selectinload(Token.order).selectinload(Order.order_items).selectinload(OrderItem.menu_item),
            selectinload(Token.order).selectinload(Order.slot)
        )
    )
    return result.scalars().all()


@router.get("/arrived", response_model=List[TokenResponse])
async def get_arrived_tokens(
    category: Optional[MenuCategory] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Get all tokens that have ARRIVED and are in the Active Queue.

    If a category is provided, filters for tokens that have unserved items in that specific category.

    Args:
        category (Optional[MenuCategory], optional): Filter by menu category.
        db (AsyncSession): Database session.

    Returns:
        List[TokenResponse]: List of active tokens ordered by arrival time.
    """
    query = (
        select(Token)
        .join(ActiveQueue, Token.id == ActiveQueue.token_id)
        .order_by(ActiveQueue.arrival_time)
        .options(
            selectinload(Token.order).selectinload(Order.order_items).selectinload(OrderItem.menu_item),
            selectinload(Token.order).selectinload(Order.slot)
        )
    )

    if category:
        # Optimized Filter Logic: Token must have at least one unserved item in the target category.
        # Implemented via application-side filtering to maintain complex relationship integrity 
        # without incurring excessive join overhead on the database layer.
        pass

    result = await db.execute(query)
    all_tokens = result.scalars().all()

    if category:
        filtered_tokens = []
        for token in all_tokens:
            has_relevant_items = any(
                item.menu_item.category == category and not item.is_served
                for item in token.order.order_items
            )
            if has_relevant_items:
                filtered_tokens.append(token)
        return filtered_tokens

    return all_tokens


@router.get("/served", response_model=List[TokenResponse])
async def get_served_tokens(db: AsyncSession = Depends(get_db)):
    """
    Get a history of recently SERVED tokens.

    Returns the last 50 served tokens.

    Args:
        db (AsyncSession): Database session.

    Returns:
        List[TokenResponse]: List of served tokens ordered by served time (descending).
    """
    result = await db.execute(
        select(Token)
        .where(Token.status == TokenStatus.SERVED)
        .order_by(Token.served_time.desc())
        .limit(50)
        .options(
            selectinload(Token.order).selectinload(Order.order_items).selectinload(OrderItem.menu_item),
            selectinload(Token.order).selectinload(Order.slot)
        )
    )
    return result.scalars().all()


@router.post("/serve/{token_id}")
async def serve_token_category(
    token_id: int,
    category: Optional[MenuCategory] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Serve items within a token's order.

    - If a category is provided, marks only items of that category as served.
    - If no category is provided, marks all items as served.
    - If all items in the order become served, the token status is updated to SERVED and removed from the active queue.

    Args:
        token_id (int): ID of the token.
        category (Optional[MenuCategory], optional): Specific category to serve.
        db (AsyncSession): Database session.

    Returns:
        dict: Status message indicating partial or full service.

    Raises:
        HTTPException: If the token is not found.
    """
    # 1. Fetch Token
    token_query = await db.execute(
        select(Token)
        .where(Token.id == token_id)
        .options(
            selectinload(Token.order).selectinload(Order.order_items).selectinload(OrderItem.menu_item)
        )
    )
    token = token_query.scalar_one_or_none()
    if not token:
        raise HTTPException(status_code=404, detail="Token not found")

    # 2. Mark Items as Served
    items_updates = False
    for item in token.order.order_items:
        should_serve = False
        if category:
            if item.menu_item.category == category:
                should_serve = True
        else:
            should_serve = True # Serve all
        
        if should_serve and not item.is_served:
            item.is_served = True
            items_updates = True

    if not items_updates:
         # Maybe already served? Just check global status
         pass

    await db.commit() # Save item states

    # 3. Check if EVERYTHING is served
    # Reload items to be sure? No, logic above is sufficient if we iterate all.
    all_served = all(item.is_served for item in token.order.order_items)

    if all_served:
         # Mark Token as SERVED
         token.status = TokenStatus.SERVED
         token.served_time = datetime.now(timezone.utc)  # Use timezone-aware datetime
         
         # 🕒 Calculate Dining Duration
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
         
         if max_duration == 0:
             max_duration = 5
             
         token.dining_duration = max_duration
         
         # Remove from ActiveQueue
         await db.execute(
             delete(ActiveQueue).where(ActiveQueue.token_id == token.id)
         )
         await db.commit()
         
         # Broadcast Global Completion
         await manager.broadcast(
             {
                 "type": "token_served",
                 "token_id": token.id,
                 "token_number": token.token_number
             },
             "queue"
         )
         return {"message": "Token fully served", "status": "SERVED"}
    
    return {"message": f"Category {category} served", "status": "PARTIAL"}


# Keep Status endpoint (Simplified)
@router.get("/status", response_model=QueueStatusResponse)
async def queue_status(db: AsyncSession = Depends(get_db)):
    """
    Get the current status of the queue.

    Includes total count, estimated wait time, and list of tokens.

    Args:
        db (AsyncSession): Database session.

    Returns:
        QueueStatus: Current queue status.
    """
    return await crud_queue.get_queue_status(db)