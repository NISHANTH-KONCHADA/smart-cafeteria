from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from app.database import get_db
from app.crud import queue as crud_queue
from app.schemas.schemas import TokenResponse
from app.models.models import Token, Order, OrderItem
from app.websockets.manager import manager
from app.crud.tokens import get_token_by_order_id
from app.dependencies.auth import get_current_student
from app.crud.queue import mark_token_arrived

router = APIRouter(prefix="/tokens", tags=["tokens"])
@router.get("/pending/all", response_model=list[TokenResponse])
async def get_pending_tokens(db: AsyncSession = Depends(get_db)):
    """
    Get all pending tokens.

    Args:
        db (AsyncSession): Database session.

    Returns:
        List[TokenResponse]: List of pending tokens.
    """
    from app.models.models import TokenStatus
    result = await db.execute(
        select(Token).where(Token.status == TokenStatus.PENDING)
        .order_by(Token.created_at)
    )
    return result.scalars().all()

@router.get("/{token_id}", response_model=TokenResponse)
async def get_token(token_id: int, db: AsyncSession = Depends(get_db)):
    """
    Get detailed information about a specific token.

    Includes queue position and estimated wait time if the token is active.

    Args:
        token_id (int): ID of the token.
        db (AsyncSession): Database session.

    Returns:
        TokenResponse: Token details.

    Raises:
        HTTPException: If token is not found.
    """
    result = await db.execute(select(Token).where(Token.id == token_id))
    token = result.scalar_one_or_none()
    
    if not token:
        raise HTTPException(status_code=404, detail="Token not found")
    
    # Get position if in queue
    position, wait_time = await crud_queue.get_token_position(db, token_id)
    
    return TokenResponse(
        id=token.id,
        token_number=token.token_number,
        order_id=token.order_id,
        status=token.status,
        arrival_time=token.arrival_time,
        served_time=token.served_time,
        created_at=token.created_at,
        position_in_queue=position,
        estimated_wait_minutes=wait_time,
        dining_duration=token.dining_duration
    )

@router.post("/{token_id}/arrive", status_code=status.HTTP_200_OK)
async def mark_arrived(
    token_id: int,
    db: AsyncSession = Depends(get_db)
):
    """
    Mark a token as arrived.

    Updates status to ARRIVED, adds to active queue, and broadcasts update.

    Args:
        token_id (int): ID of the token.
        db (AsyncSession): Database session.
    """
    active_entry = await mark_token_arrived(db, token_id)

    # ✅ Broadcast queue update
    await manager.broadcast(
        {
            "type": "token_arrived",
            "token_id": active_entry.token_id,
        },
        "queue"
    )

@router.post("/arrive-by-number", status_code=status.HTTP_200_OK)
async def mark_arrived_by_number(
    data: dict, # expect {"token_number": "T-123"}
    db: AsyncSession = Depends(get_db)
):
    """
    Mark a token as arrived using its display number.

    Args:
        data (dict): JSON body containing "token_number".
        db (AsyncSession): Database session.

    Returns:
        dict: Confirmation message.
    """
    token_number = data.get("token_number")
    from app.crud.queue import mark_token_arrived_by_number
    active_entry = await mark_token_arrived_by_number(db, token_number)

    # ✅ Broadcast
    await manager.broadcast(
        {
            "type": "token_arrived",
            "token_id": active_entry.token_id,
        },
        "queue"
    )

    return {"message": "Arrived", "token_number": token_number}
    
@router.get("/order/{order_id}", response_model=TokenResponse)
async def get_token_by_order(
    order_id: int,
    db: AsyncSession = Depends(get_db),
):
    """
    Get the token associated with a specific order.

    Args:
        order_id (int): ID of the order.
        db (AsyncSession): Database session.

    Returns:
        TokenResponse: Token details.

    Raises:
        HTTPException: If token is not found.
    """
    result = await db.execute(
        select(Token)
        .options(
            selectinload(Token.order).options(
                selectinload(Order.order_items).selectinload(OrderItem.menu_item),
                selectinload(Order.slot)
            )
        )
        .where(Token.order_id == order_id)
    )
    token = result.scalar_one_or_none()

    if not token:
        raise HTTPException(status_code=404, detail="Token not found")

    return token


