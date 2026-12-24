from sqlalchemy.ext.asyncio import AsyncSession
from app.websockets.manager import manager
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from fastapi import HTTPException
from decimal import Decimal
from datetime import datetime
import uuid
from app.models.models import Token, ActiveQueue
from sqlalchemy.orm import selectinload
from datetime import datetime

from app.models.models import (
    Order,
    OrderItem,
    Slot,
    MenuItem,
    OrderStatus,
    TokenStatus
)
from app.schemas.schemas import OrderCreate


async def create_order(
    db: AsyncSession,
    student_id: int,
    order_data: OrderCreate
):
    """
    Create a new order for a student.

    Validates slot availability, checks stock, ensures fairness (one active order per student),
    and creates the order and order items.

    Args:
        db (AsyncSession): The database session.
        student_id (int): The ID of the student placing the order.
        order_data (OrderCreate): The order details including items and slot.

    Returns:
        Order: The created Order object with loaded items.

    Raises:
        HTTPException: If slot is not found, fully booked, or if items are unavailable/out of stock.
    """
    # 1️⃣ Validate slot
    slot = await db.get(Slot, order_data.slot_id)
    if not slot:
        raise HTTPException(status_code=404, detail="Slot not found")

    # Time Validation: Prevent booking past slots or slots within 20 mins
    from datetime import datetime, timedelta, timezone
    ist_offset = timezone(timedelta(hours=5, minutes=30))
    now_ist = datetime.now(ist_offset)
    slot_dt = datetime.combine(slot.date, slot.start_time).replace(tzinfo=ist_offset)
    booking_threshold = now_ist + timedelta(minutes=20)

    if slot_dt < booking_threshold:
        raise HTTPException(status_code=400, detail="This slot is closed for new bookings.")

    # 2️⃣ Capacity check
    # Sum of all people in PENDING/PAID orders for this slot
    result = await db.execute(
        select(func.sum(Order.number_of_people)).where(
            Order.slot_id == slot.id,
            Order.status.in_([OrderStatus.PENDING, OrderStatus.PAID])
        )
    )
    current_booked = result.scalar() or 0
    
    # Check if adding new people exceeds capacity
    if current_booked + order_data.number_of_people > slot.capacity:
        raise HTTPException(
            status_code=400, 
            detail=f"Slot capacity exceeded. Available: {slot.capacity - current_booked}"
        )

    # 3️⃣ Fairness Rule: Check for ACTIVE (unserved) tokens
    # Join with Token table to check status
    stmt = (
        select(Order)
        .join(Token, Order.id == Token.order_id)
        .where(
            Order.student_id == student_id,
            Token.status.in_([TokenStatus.PENDING, TokenStatus.ARRIVED]) 
        )
    )
    active_token = await db.execute(stmt)
    if active_token.scalar_one_or_none():
        raise HTTPException(
            status_code=400, 
            detail="You have an active order. Please wait until it is SERVED."
        )

    # 4️⃣ Create order
    order = Order(
        student_id=student_id,
        slot_id=slot.id,
        status=OrderStatus.PENDING,
        total_amount=Decimal("0.00"),
        number_of_people=order_data.number_of_people
    )
    db.add(order)
    await db.flush()  # get order.id

    total = Decimal("0.00")

    # 5️⃣ Add items
    for item in order_data.items:
        menu_item = await db.get(MenuItem, item.menu_item_id)
        if not menu_item or not menu_item.is_available:
            raise HTTPException(
                status_code=400,
                detail=f"Menu item {item.menu_item_id} unavailable"
            )

        # 🛑 STOCK CHECK
        if menu_item.quantity < item.quantity:
            raise HTTPException(
                status_code=400,
                detail=f"Insufficient stock for {menu_item.name}. Available: {menu_item.quantity}"
            )

        # 🔻 DECREMENT STOCK
        menu_item.quantity -= item.quantity
        
        # Auto-mark unavailable if 0? Optional, but let's keep it available=True but qty=0 for now.
        if menu_item.quantity == 0:
            menu_item.is_available = False # Or keep true and show OOS

        total += menu_item.price * item.quantity

        db.add(
            OrderItem(
                order_id=order.id,
                menu_item_id=menu_item.id,
                quantity=item.quantity,
                price_at_order=menu_item.price
            )
        )

    order.total_amount = total

    # 6️⃣ Commit
    await db.commit()

    # 7️⃣ 🔥 RELOAD ORDER WITH ITEMS + MENU ITEMS
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item),
            selectinload(Order.slot)
        )
        .where(Order.id == order.id)
    )

    order = result.scalar_one()

    # 🔥 Pydantic handles order.order_items automatically now
    pass

    # 📡 Broadcast Menu Update to everyone
    await manager.broadcast({"type": "menu_update"}, "menu")

    return order

async def confirm_payment(
    db: AsyncSession,
    order_id: int,
    payment_id: str,
    student_id: int,
):
    """
    Confirm payment for an order and generate a queue token.

    Args:
        db (AsyncSession): The database session.
        order_id (int): The ID of the order to confirm.
        payment_id (str): The payment transaction ID.

    Returns:
        Order: The updated Order object with payment details and generated token.

    Raises:
        HTTPException: If order is not found or already paid.
    """
    # 1️⃣ Get order — scoped to the owning student
    result = await db.execute(
        select(Order).where(
            Order.id == order_id,
            Order.student_id == student_id,
        )
    )
    order = result.scalar_one_or_none()

    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    if order.status == OrderStatus.PAID:
        raise HTTPException(status_code=400, detail="Order already paid")

    # 2️⃣ Mark order as PAID
    order.status = OrderStatus.PAID
    order.payment_id = payment_id

    # 3️⃣ 🔥 AUTO CREATE TOKEN
    token_number = f"TKN-{uuid.uuid4().hex[:6].upper()}"

    token = Token(
        token_number=token_number,
        order_id=order.id,
        status=TokenStatus.PENDING,
    )

    db.add(token)
    await db.flush()  # get token.id
    await db.commit()
    # 4️⃣ 🔥 RELOAD ORDER WITH ITEMS (Fix for Pydantic Response)
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item),
            selectinload(Order.slot)
        )
        .where(Order.id == order.id)
    )
    order = result.scalar_one()

    return order

async def get_order_by_id(
    db: AsyncSession,
    order_id: int,
    student_id: int
):
    """
    Retrieve an order by its ID for a specific student.

    Args:
        db (AsyncSession): The database session.
        order_id (int): The ID of the order.
        student_id (int): The ID of the student requesting the order.

    Returns:
        Order: The Order object if found and belongs to the student.

    Raises:
        HTTPException: If the order is not found.
    """
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item),
            selectinload(Order.token),
            selectinload(Order.slot)
        )
        .where(
            Order.id == order_id,
            Order.student_id == student_id
        )
    )

    order = result.scalar_one_or_none()

    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    # 🔥 Pydantic manages mapping
    pass

    return order

async def get_student_orders(
    db: AsyncSession,
    student_id: int
):
    """
    Retrieve all orders placed by a specific student.

    Args:
        db (AsyncSession): The database session.
        student_id (int): The ID of the student.

    Returns:
        List[Order]: A list of Order objects ordered by creation date (descending).
    """
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item),
            selectinload(Order.token),
            selectinload(Order.slot)
        )
        .where(Order.student_id == student_id)
        .order_by(Order.created_at.desc())
    )
    
    orders = result.scalars().all()

    # 🔥 Pydantic manages mapping
    pass

    return orders

async def cancel_order(
    db: AsyncSession,
    order_id: int,
    student_id: int,
):
    """
    Cancel a pending order and restore stock.

    Args:
        db (AsyncSession): The database session.
        order_id (int): The ID of the order to cancel.
        student_id (int): The ID of the student requesting cancellation.

    Returns:
        dict: A message confirming cancellation.

    Raises:
        HTTPException: If the order is not found or provided order is not in PENDING status.
    """
    # 1️⃣ Fetch Order with Items to restore stock — scoped to the owning student
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item)
        )
        .where(
            Order.id == order_id,
            Order.student_id == student_id,
        )
    )
    order = result.scalar_one_or_none()

    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    if order.status != OrderStatus.PENDING:
        raise HTTPException(status_code=400, detail="Only pending orders can be cancelled")

    # 2️⃣ Restore Stock
    for item in order.order_items:
        if item.menu_item:
            item.menu_item.quantity += item.quantity
            # Optional: Mark available if it was OOS
            if item.menu_item.quantity > 0:
                item.menu_item.is_available = True

    # 3️⃣ Update Status
    order.status = OrderStatus.CANCELLED
    
    await db.commit()
    return {"message": "Order cancelled and stock restored"}