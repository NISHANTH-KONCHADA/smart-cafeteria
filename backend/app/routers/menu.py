from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, text
from sqlalchemy.exc import IntegrityError
from typing import Optional

from app.database import get_db
from app.models.models import MenuItem
from app.schemas.schemas import MenuItemCreate, MenuItemResponse

router = APIRouter(prefix="/menu", tags=["menu"])


from app.crud import menu as crud_menu


def _get_allowed_meal_types(slot_time: Optional[str]) -> Optional[list[str]]:
    """
    Given HH:MM slot time, return which meal types must overlap with an item's meal_types.
    Returns None = no filter (return everything).
    """
    if not slot_time:
        return None
    try:
        parts = slot_time.split(":")
        hour = int(parts[0])
        minute = int(parts[1]) if len(parts) > 1 else 0
    except (ValueError, IndexError):
        return None

    total_min = hour * 60 + minute
    # Breakfast: 7:00 – 11:00
    if 420 <= total_min <= 660:
        return ["BREAKFAST", "ALL_DAY"]
    # Lunch: 11:30 – 15:30
    elif 690 <= total_min <= 930:
        return ["LUNCH", "ALL_DAY"]
    # Dinner: 17:00 – 21:00
    elif 1020 <= total_min <= 1260:
        return ["DINNER", "ALL_DAY"]
    # Outside all meal windows — return all available items
    else:
        return None


@router.get("", response_model=list[MenuItemResponse])
async def get_menu(
    available_only: bool = True,
    slot_time: Optional[str] = Query(
        None,
        description="Slot start time HH:MM — filters items to those available in this meal period."
    ),
    db: AsyncSession = Depends(get_db)
):
    """
    Get menu items filtered by meal type for a given slot time.
    Breakfast (7-11): BREAKFAST + ALL_DAY items
    Lunch (11:30-15:30): LUNCH + ALL_DAY items
    Dinner (17-21): DINNER + ALL_DAY items
    No slot_time: all available items
    """
    allowed = _get_allowed_meal_types(slot_time)

    if allowed is None:
        # No time filter — return all available items
        base = "SELECT * FROM menu_items"
        if available_only:
            base += " WHERE is_available = true"
        base += " ORDER BY category, name"
        result = await db.execute(text(base))
    else:
        # Build inline SQL array literal: ARRAY['BREAKFAST','ALL_DAY']
        # Safe to use f-string here — allowed values are hardcoded, never user input
        quoted = ",".join(f"'{t}'" for t in allowed)
        array_literal = f"ARRAY[{quoted}]"

        avail_clause = "is_available = true AND " if available_only else ""
        sql = text(
            f"SELECT * FROM menu_items "
            f"WHERE {avail_clause}meal_types && {array_literal}::TEXT[] "
            f"ORDER BY category, name"
        )
        result = await db.execute(sql)

    rows = result.mappings().all()
    item_ids = [r["id"] for r in rows]
    if not item_ids:
        return []

    orm_result = await db.execute(
        select(MenuItem).where(MenuItem.id.in_(item_ids))
    )
    return orm_result.scalars().all()





@router.post("", response_model=MenuItemResponse)
async def create_menu_item(
    item: MenuItemCreate,
    db: AsyncSession = Depends(get_db)
):
    """Create a new menu item."""
    is_available = item.quantity > 0

    menu_item = MenuItem(
        name=item.name,
        price=item.price,
        description=item.description,
        category=item.category,
        meal_types=item.meal_types,
        is_available=is_available,
        quantity=item.quantity
    )

    db.add(menu_item)
    await db.commit()
    await db.refresh(menu_item)
    return menu_item


@router.put("/{item_id}", response_model=MenuItemResponse)
async def update_menu_item(
    item_id: int,
    item_update: MenuItemCreate,
    db: AsyncSession = Depends(get_db)
):
    """Update an existing menu item."""
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    db_item = result.scalar_one_or_none()

    if not db_item:
        raise HTTPException(status_code=404, detail="Item not found")

    is_available = item_update.quantity > 0

    db_item.name = item_update.name
    db_item.price = item_update.price
    db_item.description = item_update.description
    db_item.category = item_update.category
    db_item.meal_types = item_update.meal_types
    db_item.is_available = is_available
    db_item.quantity = item_update.quantity

    await db.commit()
    await db.refresh(db_item)
    return db_item


@router.delete("/{item_id}")
async def delete_menu_item(
    item_id: int,
    db: AsyncSession = Depends(get_db)
):
    """Delete a menu item."""
    result = await db.execute(select(MenuItem).where(MenuItem.id == item_id))
    db_item = result.scalar_one_or_none()

    if not db_item:
        raise HTTPException(status_code=404, detail="Item not found")

    try:
        await db.execute(
            MenuItem.__table__.delete().where(MenuItem.id == item_id)
        )
        await db.commit()
    except IntegrityError:
        await db.rollback()
        raise HTTPException(
            status_code=409,
            detail=f"Cannot delete '{db_item.name}' — it is linked to existing orders."
        )

    return {"message": "Item deleted successfully"}