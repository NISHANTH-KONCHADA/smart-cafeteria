from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.models.models import MenuItem
from typing import List

async def get_menu_items(db: AsyncSession, available_only: bool = True) -> List[MenuItem]:
    """
    Retrieve a list of menu items from the database.

    Args:
        db (AsyncSession): The database session.
        available_only (bool): If True, returns only items that are currently available.

    Returns:
        List[MenuItem]: A list of MenuItem objects.
    """
    query = select(MenuItem)
    if available_only:
        query = query.where(MenuItem.is_available == True)
    result = await db.execute(query)
    return result.scalars().all()

async def get_menu_item(db: AsyncSession, item_id: int) -> MenuItem:
    """
    Retrieve a specific menu item by its ID.

    Args:
        db (AsyncSession): The database session.
        item_id (int): The ID of the menu item to retrieve.

    Returns:
        MenuItem: The MenuItem object if found, otherwise None.
    """
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    return result.scalar_one_or_none()