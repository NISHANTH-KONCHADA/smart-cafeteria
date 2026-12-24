from sqlalchemy import (
    Column,
    Integer,
    String,
    Numeric,
    Boolean,
    DateTime,
    Date,
    Time,
    ForeignKey,
    Enum,
    CheckConstraint,
    Index,
    ARRAY
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
import enum

from app.database import Base


# ============================
# ENUMS
# ============================

class OrderStatus(str, enum.Enum):
    """
    Enumeration representing the status of an order.

    Attributes:
        PENDING (str): The order has been created but not yet processed or paid.
        PAID (str): The order has been successfully paid for.
        CANCELLED (str): The order has been cancelled.
        COMPLETED (str): The order has been fulfilled and completed.
    """
    PENDING = "PENDING"
    PAID = "PAID"
    CANCELLED = "CANCELLED"
    COMPLETED = "COMPLETED"


class TokenStatus(str, enum.Enum):
    """
    Enumeration representing the status of a token in the queue.

    Attributes:
        PENDING (str): The token is active and waiting in the queue.
        ARRIVED (str): The student has arrived at the counter.
        SERVED (str): The order associated with the token has been served.
        NO_SHOW (str): The student did not show up when called.
        CANCELLED (str): The token has been cancelled.
    """
    PENDING = "PENDING"
    ARRIVED = "ARRIVED"
    SERVED = "SERVED"
    NO_SHOW = "NO_SHOW"
    CANCELLED = "CANCELLED"


class MenuCategory(str, enum.Enum):
    """
    Enumeration representing categories of menu items.

    Attributes:
        SNACKS (str): Light food items or snacks.
        MAIN_COURSE (str): Heavy food items or main meals.
        BEVERAGES (str): Drinks and beverages.
    """
    SNACKS = "SNACKS"
    MAIN_COURSE = "MAIN_COURSE"
    BEVERAGES = "BEVERAGES"


class MealType(str, enum.Enum):
    """
    Enumeration representing the meal time availability of a menu item.

    Attributes:
        BREAKFAST (str): Available during breakfast slot (7:30 AM – 10:00 AM).
        LUNCH (str): Available during lunch slot (12:00 PM – 3:00 PM).
        DINNER (str): Available during dinner slot (6:00 PM – 8:00 PM).
        ALL_DAY (str): Available during all working hours (Snacks & Beverages).
    """
    BREAKFAST = "BREAKFAST"
    LUNCH = "LUNCH"
    DINNER = "DINNER"
    ALL_DAY = "ALL_DAY"


# ============================
# MODELS
# ============================

class MenuItem(Base):
    """
    SQLAlchemy model for menu items available in the cafeteria.

    Attributes:
        id (int): Unique identifier for the menu item.
        name (str): Name of the menu item.
        price (Decimal): Price of the menu item.
        description (str): Description of the menu item.
        category (MenuCategory): Category of the item (e.g., SNACKS, BEVERAGES).
        is_available (bool): Indicates if the item is currently available for ordering.
        quantity (int): Number of items available in stock.
        created_at (datetime): Timestamp when the item was added to the menu.
        order_items (list[OrderItem]): List of order items associated with this menu item.
    """
    __tablename__ = "menu_items"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    price = Column(Numeric(10, 2), nullable=False)
    description = Column(String)
    # NEW: Category for segregation
    category = Column(
        Enum(
            MenuCategory,
            name="menucategory",
            # create_type=False  <-- REMOVED
        ),
        default=MenuCategory.SNACKS,
        nullable=False,
        index=True
    )
    is_available = Column(Boolean, default=True)
    quantity = Column(Integer, default=0, nullable=False)
    # Multi-select meal types: can be any combination of BREAKFAST, LUNCH, DINNER, ALL_DAY
    meal_types = Column(ARRAY(String), nullable=False, default=["ALL_DAY"])
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    order_items = relationship("OrderItem", back_populates="menu_item")


class Slot(Base):
    """
    SQLAlchemy model for booking slots in the cafeteria.

    Attributes:
        id (int): Unique identifier for the slot.
        start_time (time): Start time of the slot.
        end_time (time): End time of the slot.
        capacity (int): Maximum number of orders/students allowed in this slot.
        date (date): Date for which the slot is scheduled.
        created_at (datetime): Timestamp when the slot was created.
        orders (list[Order]): List of orders placed for this slot.
    """
    __tablename__ = "slots"

    id = Column(Integer, primary_key=True, index=True)
    start_time = Column(Time, nullable=False)
    end_time = Column(Time, nullable=False)
    capacity = Column(Integer, nullable=False)
    date = Column(Date, nullable=False, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    orders = relationship("Order", back_populates="slot")


class Student(Base):
    """
    SQLAlchemy model for student information and authentication.

    Attributes:
        id (int): Unique identifier for the student.
        register_no (str): Student registration number (optional).
        name (str): Full name of the student.
        email (str): Student's email address, used for authentication.
        phone (str): Student's phone number (optional).
        course (str): Student's course (e.g., B.Tech CSE).
        batch (str): Student's batch (e.g., 2021 - 2025).
        hashed_password (str): Hashed password for security.
        is_active (bool): Indicates if the student account is active.
        orders (list[Order]): List of orders placed by the student.
    """
    __tablename__ = "students"

    id = Column(Integer, primary_key=True, index=True)
    register_no = Column(String, unique=True, index=True, nullable=True)
    name = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    profile_image = Column(String, nullable=True)
    phone = Column(String, nullable=True)
    course = Column(String, nullable=True)
    batch = Column(String, nullable=True)
    hashed_password = Column(String, nullable=True)
    is_active = Column(Boolean, default=True)

    orders = relationship("Order", backref="student")


class ContactQuery(Base):
    """
    SQLAlchemy model for contact/support queries submitted by students.

    Attributes:
        id (int): Unique identifier for the query.
        name (str): Name of the student submitting.
        email (str): Email address of the student.
        phone (str): Phone number (optional).
        query_text (str): The support query text.
        created_at (datetime): Timestamp of submission.
    """
    __tablename__ = "contact_queries"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    email = Column(String, nullable=False)
    phone = Column(String, nullable=True)
    query_text = Column(String, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class OTP(Base):
    """
    SQLAlchemy model for One-Time Passwords (OTPs) used in authentication.

    Attributes:
        id (int): Unique identifier for the OTP record.
        email (str): Email address associated with the OTP.
        otp_code (str): The actual OTP code.
        expires_at (datetime): Expiration timestamp for the OTP.
        is_used (bool): Indicates if the OTP has already been used.
        created_at (datetime): Timestamp when the OTP was generated.
    """
    __tablename__ = "otps"
    
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, index=True, nullable=False)
    otp_code = Column(String, nullable=False)
    expires_at = Column(DateTime(timezone=True), nullable=False)
    is_used = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class OrderType(str, enum.Enum):
    """
    Enumeration representing the type of order.

    Attributes:
        ONLINE (str): Order placed online via the app/website.
        WALK_IN (str): Order placed physically at the cafeteria.
    """
    ONLINE = "ONLINE"
    WALK_IN = "WALK_IN"


class Order(Base):
    """
    SQLAlchemy model representing a customer order.

    Attributes:
        id (int): Unique identifier for the order.
        student_id (int, optional): ID of the student who placed the order. None for walk-ins.
        slot_id (int, optional): ID of the reserved slot.
        order_type (OrderType): Type of the order (ONLINE or WALK_IN).
        total_amount (Decimal): Total cost of the order.
        status (OrderStatus): Current status of the order (e.g., PENDING, PAID).
        payment_id (str): Payment reference ID.
        created_at (datetime): Timestamp when the order was created.
        slot (Slot): The slot associated with the order.
        order_items (list[OrderItem]): List of items included in the order.
        token (Token): The queue token associated with the order.
    """
    __tablename__ = "orders"

    id = Column(Integer, primary_key=True, index=True)
    student_id = Column(
        Integer,
        ForeignKey("students.id", ondelete="RESTRICT"),
        nullable=True,  # Allow NULL for Walk-in orders
        index=True
    )
    slot_id = Column(
        Integer,
        ForeignKey("slots.id", ondelete="RESTRICT"),
        nullable=True
    )
    
    # New Field for Walk-ins
    order_type = Column(
        Enum(
            OrderType,
            name="ordertype",
            # create_type=False  <-- REMOVED
        ),
        default=OrderType.ONLINE,
        nullable=False,
        index=True
    )

    # NEW: Number of people (1-6)
    number_of_people = Column(Integer, default=1, nullable=False)

    total_amount = Column(Numeric(10, 2), nullable=False)

    # 🔴 FIXED: explicit Postgres enum mapping
    status = Column(
        Enum(
            OrderStatus,
            name="orderstatus",
            # create_type=False  <-- REMOVED
        ),
        default=OrderStatus.PENDING,
        nullable=False,
        index=True
    )

    payment_id = Column(String(100), unique=True)
    razorpay_order_id = Column(String(100), unique=True, index=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    slot = relationship("Slot", back_populates="orders")
    order_items = relationship(
        "OrderItem",
        back_populates="order",
        cascade="all, delete-orphan"
    )
    token = relationship(
        "Token",
        back_populates="order",
        uselist=False,
        cascade="all, delete-orphan"
    )

    __table_args__ = (
        # Capacity SUM query filters on (slot_id, status) for every order
        Index("ix_orders_slot_status", "slot_id", "status"),
    )


class OrderItem(Base):
    """
    SQLAlchemy model representing an individual item within an order.

    Attributes:
        id (int): Unique identifier for the order item.
        order_id (int): Foreign key to the parent Order.
        menu_item_id (int): Foreign key to the MenuItem.
        quantity (int): Number of units ordered.
        price_at_order (Decimal): Price of the item at the time of order (to handle price changes).
        is_served (bool): Indicates if this specific item has been served.
        order (Order): The parent order.
        menu_item (MenuItem): The details of the menu item.
    """
    __tablename__ = "order_items"

    id = Column(Integer, primary_key=True, index=True)
    order_id = Column(
        Integer,
        ForeignKey("orders.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    menu_item_id = Column(
        Integer,
        ForeignKey("menu_items.id"),
        nullable=False,
        index=True
    )
    quantity = Column(Integer, nullable=False)
    price_at_order = Column(Numeric(10, 2), nullable=False)
    # NEW: Track if this specific item group has been served
    is_served = Column(Boolean, default=False, nullable=False)

    order = relationship("Order", back_populates="order_items")
    menu_item = relationship("MenuItem", back_populates="order_items")

    __table_args__ = (
        CheckConstraint("quantity > 0", name="check_quantity_positive"),
    )


class Token(Base):
    """
    SQLAlchemy model representing a queue token for an order.

    Attributes:
        id (int): Unique identifier for the token.
        token_number (str): Displayable token number (e.g., "A-123").
        order_id (int): Foreign key to the associated Order.
        status (TokenStatus): Current status of the token (e.g., PENDING, SERVED).
        arrival_time (datetime): Timestamp when the student arrived.
        served_time (datetime): Timestamp when the order was served.
        created_at (datetime): Timestamp when the token was generated.
        order (Order): The associated order.
        queue_entry (ActiveQueue): The active queue entry if the token is currently in queue.
    """
    __tablename__ = "tokens"

    id = Column(Integer, primary_key=True, index=True)
    token_number = Column(String, unique=True, nullable=False)
    order_id = Column(
        Integer,
        ForeignKey("orders.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )

    # 🔴 FIXED: MUST match Postgres enum
    status = Column(
        Enum(
            TokenStatus,
            name="tokenstatus",
            # create_type=False  <-- REMOVED
        ),
        default=TokenStatus.PENDING,
        nullable=False
    )

    # NEW: Calculated dining duration in minutes (5, 10, or 30)
    dining_duration = Column(Integer, nullable=True)

    arrival_time = Column(DateTime(timezone=True), nullable=True)
    served_time = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    order = relationship("Order", back_populates="token")
    queue_entry = relationship(
        "ActiveQueue",
        back_populates="token",
        uselist=False,
        cascade="all, delete-orphan"
    )


class ActiveQueue(Base):
    """
    SQLAlchemy model representing the active queue of orders waiting to be served.

    Attributes:
        id (int): Unique identifier for the queue entry.
        token_id (int): Foreign key to the Token being queued.
        arrival_time (datetime): Timestamp when the token entered the queue.
        position (int): Current position in the queue.
        created_at (datetime): Timestamp when the queue entry was created.
        token (Token): The associated token.
    """
    __tablename__ = "active_queue"

    id = Column(Integer, primary_key=True, index=True)
    token_id = Column(
        Integer,
        ForeignKey("tokens.id", ondelete="CASCADE"),
        unique=True,
        nullable=False
    )
    arrival_time = Column(DateTime(timezone=True), server_default=func.now())
    position = Column(Integer, nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    token = relationship("Token", back_populates="queue_entry")
