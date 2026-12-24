from pydantic import BaseModel, Field, ConfigDict
from typing import Optional, List
from datetime import datetime, date, time
from decimal import Decimal
from enum import Enum

class OrderStatus(str, Enum):
    """
    Enumeration representing the status of an order.

    Attributes:
        PENDING: Order created but not processed or paid.
        PAID: Order paid successfully.
        CANCELLED: Order cancelled.
        COMPLETED: Order fulfilled.
    """
    PENDING = "PENDING"
    PAID = "PAID"
    CANCELLED = "CANCELLED"
    COMPLETED = "COMPLETED"

class TokenStatus(str, Enum):
    """
    Enumeration representing the status of a queue token.

    Attributes:
        PENDING: Active and waiting in queue.
        ARRIVED: Student arrived at counter.
        SERVED: Order served.
        NO_SHOW: Student did not appear.
        CANCELLED: Token cancelled.
    """
    PENDING = "PENDING"
    ARRIVED = "ARRIVED"
    SERVED = "SERVED"
    NO_SHOW = "NO_SHOW"
    CANCELLED = "CANCELLED"

class MenuCategory(str, Enum):
    """
    Enumeration for menu item categories.

    Attributes:
        SNACKS: Snack items.
        MAIN_COURSE: Main meal items.
        BEVERAGES: Drinks.
    """
    SNACKS = "SNACKS"
    MAIN_COURSE = "MAIN_COURSE"
    BEVERAGES = "BEVERAGES"

class MealType(str, Enum):
    """
    Enumeration for meal time availability.

    Attributes:
        BREAKFAST: Available 7:30 AM – 10:00 AM.
        LUNCH: Available 12:00 PM – 3:00 PM.
        DINNER: Available 6:00 PM – 8:00 PM.
        ALL_DAY: Snacks & Beverages, always available.
    """
    BREAKFAST = "BREAKFAST"
    LUNCH = "LUNCH"
    DINNER = "DINNER"
    ALL_DAY = "ALL_DAY"

# Menu Item Schemas
class MenuItemBase(BaseModel):
    """
    Base schema for Menu Item data.

    Attributes:
        name (str): Name of the item.
        price (Decimal): Price of the item.
        description (Optional[str]): Short description.
        category (MenuCategory): Category of the item.
        is_available (bool): Availability status.
        quantity (int): Stock quantity.
    """
    name: str
    price: Decimal
    description: Optional[str] = None
    category: MenuCategory = MenuCategory.SNACKS
    meal_types: List[str] = ["ALL_DAY"]
    is_available: bool = True
    quantity: int = 0

class MenuItemCreate(MenuItemBase):
    """
    Schema for creating a new Menu Item.
    Inherits all fields from MenuItemBase.
    """
    pass

class MenuItemResponse(MenuItemBase):
    """
    Schema for Menu Item response.

    Attributes:
        id (int): Unique identifier.
        created_at (datetime): Creation timestamp.
    """
    id: int
    created_at: datetime
    
    model_config = ConfigDict(from_attributes=True)

# Slot Schemas
class SlotBase(BaseModel):
    """
    Base schema for Slot data.

    Attributes:
        start_time (time): Slot start time.
        end_time (time): Slot end time.
        capacity (int): Total capacity.
        date (date): Date of the slot.
    """
    start_time: time
    end_time: time
    capacity: int
    date: date

class SlotCreate(SlotBase):
    """
    Schema for creating a new Slot.
    Inherits all fields from SlotBase.
    """
    pass

class SlotAvailability(SlotBase):
    """
    Schema for checking slot availability.

    Attributes:
        id (int): Slot ID.
        remaining_capacity (int): Number of spots left.
    """
    id: int
    remaining_capacity: int
    
    model_config = ConfigDict(from_attributes=True)

class SlotResponse(SlotBase):
    """
    Schema for Slot response.

    Attributes:
        id (int): Slot ID.
        created_at (datetime): Creation timestamp.
    """
    id: int
    created_at: datetime
    
    model_config = ConfigDict(from_attributes=True)

# Order Item Schemas
class OrderItemCreate(BaseModel):
    """
    Schema for creating an order item within an order.

    Attributes:
        menu_item_id (int): ID of the menu item.
        quantity (int): Quantity to order (1-10).
    """
    menu_item_id: int
    quantity: int = Field(gt=0, le=10)

class OrderItemSchema(BaseModel): 
    """
    General schema for an order item.

    Attributes:
        menu_item_id (int): ID of the menu item.
        quantity (int): Quantity ordered.
    """
    menu_item_id: int
    quantity: int

class OrderItemResponse(BaseModel):
    """
    Schema for Order Item response.

    Attributes:
        id (int): Unique identifier.
        menu_item_id (int): ID of the menu item.
        quantity (int): Quantity.
        price_at_order (Decimal): Price at the time of order.
        is_served (bool): Served status.
        menu_item_name (Optional[str]): Name of the item.
        menu_item_category (Optional[MenuCategory]): Category of the item.
        menu_item (Optional[MenuItemResponse]): Full menu item details.
    """
    id: int
    menu_item_id: int
    quantity: int
    price_at_order: Decimal
    is_served: bool = False
    menu_item_name: Optional[str] = None
    menu_item_category: Optional[MenuCategory] = None
    menu_item: Optional[MenuItemResponse] = None # Added nested object
    
    model_config = ConfigDict(from_attributes=True)

# Order Schemas
class OrderCreate(BaseModel):
    """
    Schema for creating a new Order.

    Attributes:
        slot_id (int): ID of the slot to book.
        items (List[OrderItemCreate]): List of items to order.
    """
    slot_id: int
    items: List[OrderItemCreate] = Field(min_length=1)
    number_of_people: int = Field(default=1, ge=1, le=6)

class WalkInOrderRequest(BaseModel):
    """
    Schema for creating a walk-in order (admin/staff use).

    Attributes:
        items (List[OrderItemSchema]): List of items to order.
        customer_name (Optional[str]): Name of the customer.
    """
    items: List[OrderItemSchema]
    customer_name: Optional[str] = "Walk-in Customer"

class OrderPreview(BaseModel):
    """
    Schema for previewing an order before confirmation.

    Attributes:
        order_id (int): Temporary order ID.
        slot_id (int): Slot ID.
        items (List[OrderItemResponse]): Items in the order.
        total_amount (Decimal): Calculated total.
        status (OrderStatus): Initial status.
    """
    order_id: int
    slot_id: int
    items: List[OrderItemResponse]
    total_amount: Decimal
    status: OrderStatus

class OrderPayment(BaseModel):
    """
    Schema to handle payment confirmation after Razorpay checkout.

    Attributes:
        payment_id (str): The Razorpay payment ID (e.g. ``pay_xxx``).
        razorpay_order_id (str): The Razorpay order ID created server-side.
        signature (str): HMAC signature returned by Razorpay checkout.
    """
    payment_id: str
    razorpay_order_id: str
    signature: str

class OrderResponse(BaseModel):
    """
    Schema for Order response.

    Attributes:
        id (int): Order ID.
        student_id (Optional[int]): ID of the student (if online).
        slot_id (Optional[int]): Slot ID.
        total_amount (Decimal): Total cost.
        status (OrderStatus): Order status.
        order_type (Optional[str]): "ONLINE" or "WALK_IN".
        created_at (datetime): Creation timestamp.
        payment_id (Optional[str]): Payment ID.
        order_items (List[OrderItemResponse]): List of items in the order.
    """
    id: int
    student_id: Optional[int] = None # Now optional
    slot_id: Optional[int] = None
    total_amount: Decimal
    status: OrderStatus
    order_type: Optional[str] = "ONLINE" # Added order_type
    number_of_people: int = 1
    created_at: datetime
    payment_id: Optional[str] = None
    order_items: List[OrderItemResponse] = [] # Renamed from items to match Model
    slot: Optional[SlotResponse] = None # Added detailed slot info
    
    model_config = ConfigDict(from_attributes=True)


class WalkInOrderResponse(OrderResponse):
    """
    Walk-in order response — extends OrderResponse with the generated
    queue token number so the POS can show it to the customer.
    """
    token_number: Optional[str] = None

# Token Schemas
class TokenResponse(BaseModel):
    """
    Schema for Token response.

    Attributes:
        id (int): Token ID.
        token_number (str): Display token number.
        order_id (int): Associated order ID.
        status (TokenStatus): Token status.
        arrival_time (Optional[datetime]): Time of arrival.
        served_time (Optional[datetime]): Time served.
        created_at (datetime): Creation time.
        position_in_queue (Optional[int]): Current position in queue.
        estimated_wait_minutes (Optional[int]): Estimated wait time.
        order (Optional[OrderResponse]): Associated order details.
    """
    id: int
    token_number: str
    order_id: int
    status: TokenStatus
    arrival_time: Optional[datetime] = None
    served_time: Optional[datetime] = None
    created_at: datetime
    position_in_queue: Optional[int] = None
    estimated_wait_minutes: Optional[int] = None
    dining_duration: Optional[int] = None
    order: Optional[OrderResponse] = None # Added detailed order info
    
    model_config = ConfigDict(from_attributes=True)

class TokenArrival(BaseModel):
    """
    Schema to signal token arrival.

    Attributes:
        token_id (int): ID of the token that arrived.
    """
    token_id: int

# Queue Schemas
class QueueStatus(BaseModel):
    """
    Schema for current queue status.

    Attributes:
        total_in_queue (int): Total tokens currently waiting.
        estimated_wait_minutes (int): Total estimated wait time.
        tokens_in_queue (List[TokenResponse]): List of tokens in queue.
    """
    total_in_queue: int
    estimated_wait_minutes: int
    tokens_in_queue: List[TokenResponse] = []

# class QueueServeResponse(BaseModel):
#     token_number: str
#     served_time: datetime
#     message: str


class QueueStatusResponse(BaseModel):
    """
    Schema for public-facing queue status response.

    Attributes:
        total_in_queue (int): Total tokens waiting.
        estimated_wait_minutes (int): Total estimated wait time.
        tokens_in_queue (List[str]): List of token numbers in queue.
    """
    total_in_queue: int
    estimated_wait_minutes: int
    tokens_in_queue: List[str]
