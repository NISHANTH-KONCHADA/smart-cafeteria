from fastapi import APIRouter, Depends, Query, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import date
from typing import List

from app.database import get_db
from app.models.models import Slot
from app.schemas.schemas import SlotCreate, SlotAvailability, SlotResponse
from app.crud import slots as crud_slots

router = APIRouter(prefix="/slots", tags=["slots"])


@router.post("", response_model=SlotResponse)
async def create_slot(
    slot: SlotCreate,
    db: AsyncSession = Depends(get_db)
):
    """
    Create a new time slot.

    Args:
        slot (SlotCreate): Slot data.
        db (AsyncSession): Database session.

    Returns:
        SlotResponse: The created slot.
    """
    new_slot = Slot(**slot.model_dump())
    db.add(new_slot)
    await db.commit()
    await db.refresh(new_slot)
    return new_slot


@router.get("/available", response_model=List[SlotAvailability])
async def get_available_slots(
    target_date: date = Query(...),
    db: AsyncSession = Depends(get_db)
):
    """
    Get available slots for a specific date with remaining capacity.

    Args:
        target_date (date): The date to check (query parameter).
        db (AsyncSession): Database session.

    Returns:
        List[SlotAvailability]: List of slots with capacity info.
    """
    slots_with_capacity = await crud_slots.get_available_slots(db, target_date)

    return [
    SlotAvailability(
        id=slot.id,
        start_time=slot.start_time,
        end_time=slot.end_time,
        capacity=slot.capacity,
        date=slot.date,
        remaining_capacity=remaining
    )
    for slot, remaining in slots_with_capacity
]

@router.put("/{slot_id}", response_model=SlotResponse)
async def update_slot(
    slot_id: int,
    slot_update: SlotCreate,
    db: AsyncSession = Depends(get_db)
):
    """
    Update an existing slot.

    Args:
        slot_id (int): ID of the slot to update.
        slot_update (SlotCreate): Updated data.
        db (AsyncSession): Database session.

    Returns:
        SlotResponse: The updated slot.

    Raises:
        HTTPException: If the slot is not found.
    """
    result = await db.execute(select(Slot).where(Slot.id == slot_id))
    db_slot = result.scalar_one_or_none()
    
    if not db_slot:
        raise HTTPException(status_code=404, detail="Slot not found")
        
    db_slot.start_time = slot_update.start_time
    db_slot.end_time = slot_update.end_time
    db_slot.capacity = slot_update.capacity
    db_slot.date = slot_update.date
    
    await db.commit()
    await db.refresh(db_slot)
    return db_slot

@router.delete("/{slot_id}")
async def delete_slot(
    slot_id: int,
    db: AsyncSession = Depends(get_db)
):
    """
    Delete a slot.

    Args:
        slot_id (int): ID of the slot to delete.
        db (AsyncSession): Database session.

    Returns:
        dict: Confirmation message.

    Raises:
        HTTPException: If the slot is not found.
    """
    result = await db.execute(select(Slot).where(Slot.id == slot_id))
    db_slot = result.scalar_one_or_none()
    
    if not db_slot:
        raise HTTPException(status_code=404, detail="Slot not found")
        
    await db.delete(db_slot)
    await db.commit()
    return {"message": "Slot deleted"}