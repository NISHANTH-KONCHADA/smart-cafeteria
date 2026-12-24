from sqlalchemy import select
from app.models.models import Token
from datetime import datetime, timezone
from app.models.models import TokenStatus

async def get_token_by_order_id(db, order_id: int):
    """
    Retrieve a token associated with a specific order ID.

    Args:
        db: The database session.
        order_id (int): The ID of the order.

    Returns:
        Token: The Token object if found, otherwise None.
    """
    result = await db.execute(
        select(Token).where(Token.order_id == order_id)
    )
    return result.scalar_one_or_none()

async def mark_token_arrived(db, token_id: int):
    """
    Mark a token as arrived.

    Note: This appears to be a simpler version of the logic in queue.py and might be used in different contexts.

    Args:
        db: The database session.
        token_id (int): The ID of the token.

    Returns:
        Token: The updated Token object.

    Raises:
        ValueError: If the token is not found.
    """
    token = await db.get(Token, token_id)

    if not token:
        raise ValueError("Token not found")

    token.status = TokenStatus.ARRIVED
    token.arrival_time = datetime.now(timezone.utc)

    await db.commit()
    await db.refresh(token)

    return token