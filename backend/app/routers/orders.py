from typing import List
from fastapi import APIRouter, Depends, status, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from datetime import datetime
import random
import uuid

from app.database import get_db
from app.models.models import (
    Student, Order, OrderItem, Token, ActiveQueue, 
    OrderStatus, TokenStatus, MenuItem, OrderType, Slot
)
from app.schemas.schemas import (
    OrderCreate, OrderResponse, OrderPayment, WalkInOrderRequest,
    WalkInOrderResponse
)
from app.crud.orders import (
    create_order, confirm_payment, get_order_by_id, 
    get_student_orders, cancel_order, create_payment_order
)
from app.dependencies.auth import get_current_student, get_current_admin_user
from app.websockets.manager import manager  # ✅ Correct Top-Level Import

router = APIRouter(
    prefix="/orders",
    tags=["orders"],
)

@router.get("/my", response_model=List[OrderResponse])
async def get_my_orders(
    db: AsyncSession = Depends(get_db),
    current_student: Student = Depends(get_current_student),
):
    """
    Get all orders for the currently authenticated student.
    """
    return await get_student_orders(db, current_student.id)

@router.post("", response_model=OrderResponse, status_code=status.HTTP_201_CREATED)
async def create_order_api(
    order_data: OrderCreate,
    db: AsyncSession = Depends(get_db),
    current_student: Student = Depends(get_current_student),
):
    """
    Create a new order (Regular Student Flow).
    """
    return await create_order(
        db=db,
        student_id=current_student.id,
        order_data=order_data,
    )

@router.get("/{order_id}", response_model=OrderResponse)
async def get_order(
    order_id: int,
    db: AsyncSession = Depends(get_db),
    student: Student = Depends(get_current_student),
):
    """
    Get details of a specific order.
    """
    return await get_order_by_id(
        db=db,
        order_id=order_id,
        student_id=student.id
    )

@router.post("/{order_id}/pay", response_model=OrderResponse)
async def pay_order(
    order_id: int,
    payment: OrderPayment,
    db: AsyncSession = Depends(get_db),
    student: Student = Depends(get_current_student),
):
    """
    Process payment for an order.
    """
    return await confirm_payment(
        db, order_id,
        payment.payment_id,
        payment.razorpay_order_id,
        payment.signature,
        student.id,
    )

@router.post("/{order_id}/razorpay-order")
async def razorpay_order(
    order_id: int,
    db: AsyncSession = Depends(get_db),
    student: Student = Depends(get_current_student),
):
    """
    Create a Razorpay order for checkout. Returns the order ID, amount,
    currency and publishable key_id the app needs to open Razorpay.
    """
    return await create_payment_order(db, order_id, student.id)

@router.delete("/{order_id}/cancel")
async def cancel_order_endpoint(
    order_id: int,
    db: AsyncSession = Depends(get_db),
    student: Student = Depends(get_current_student),
):
    """
    Cancel an order.
    """
    return await cancel_order(db, order_id, student.id)


# ==========================================
# WALK-IN ORDERS (Admin / Kiosk)
# ==========================================

@router.post("/walk-in", response_model=WalkInOrderResponse, status_code=status.HTTP_201_CREATED)
async def create_walk_in_order(
    order_data: WalkInOrderRequest,
    db: AsyncSession = Depends(get_db),
    _: dict = Depends(get_current_admin_user),
):
    """
    Create a walk-in order (Admin/Staff use).
    Automatically marks as PAID and ARRIVED, and adds to queue.
    """
    # Calculate total and check stock
    total_amount = 0
    order_items_objects = []
    
    for item in order_data.items:
        # Row lock prevents overselling stock on concurrent walk-in orders
        result = await db.execute(
            select(MenuItem).where(MenuItem.id == item.menu_item_id).with_for_update()
        )
        menu_item = result.scalar_one_or_none()
        if not menu_item or not menu_item.is_available:
            raise HTTPException(status_code=400, detail=f"Item {item.menu_item_id} unavailable")
        
        if menu_item.quantity < item.quantity:
            raise HTTPException(status_code=400, detail=f"Insufficient stock for {menu_item.name}")
        
        # Decrement Stock
        menu_item.quantity -= item.quantity
        
        price = menu_item.price
        total_amount += price * item.quantity
        order_items_objects.append({
            "menu_item_id": menu_item.id, 
            "quantity": item.quantity, 
            "price": price
        })

    # Create Order (Walk-in)
    # Payment is assumed collected at counter, so mark PAID immediately
    new_order = Order(
        student_id=None, # Walk-in has no student account
        slot_id=None,    # Walk-in is immediate
        total_amount=total_amount,
        status=OrderStatus.PAID,
        order_type=OrderType.WALK_IN,
        payment_id=f"CASH-{random.randint(10000,99999)}" # Placeholder payment ID
    )
    db.add(new_order)
    await db.flush() # Get ID
    
    # Create Order Items
    for obj in order_items_objects:
        db.add(OrderItem(
            order_id=new_order.id,
            menu_item_id=obj["menu_item_id"],
            quantity=obj["quantity"],
            price_at_order=obj["price"]
        ))
        
    # Generate Token immediately (ARRIVED)
    token_num = f"W-{random.randint(100, 999)}"
    new_token = Token(
        token_number=token_num,
        order_id=new_order.id,
        status=TokenStatus.ARRIVED,
        arrival_time=datetime.utcnow()
    )
    db.add(new_token)
    await db.flush()
    
    # Add to Active Queue
    new_queue_entry = ActiveQueue(
        token_id=new_token.id,
        arrival_time=datetime.utcnow()
    )
    db.add(new_queue_entry)
    
    await db.commit()
    
    # RELOAD FOR PYDANTIC RESPONSE
    result = await db.execute(
        select(Order)
        .options(
            selectinload(Order.order_items)
            .selectinload(OrderItem.menu_item)
        )
        .where(Order.id == new_order.id)
    )
    new_order = result.scalar_one()
    # Expose the queue token on the response (not a model column)
    new_order.token_number = token_num

    # WebSocket Broadcast (Menu Update & Queue Update)
    
    # Broadcast to queue channel for admin/users
    await manager.broadcast({"type": "queue_update"}, "queue")
    
    # Broadcast to menu channel (if anyone listening) to update stock
    await manager.broadcast({"type": "menu_update"}, "menu") 

    return new_order
