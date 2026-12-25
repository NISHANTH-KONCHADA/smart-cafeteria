"""
Smart Cafeteria Backend — Application Entry Point.

This module initializes the FastAPI application, configures CORS middleware,
registers all API routers, and sets up the database and scheduler on startup.

Routers registered:
    - ``/auth``      — Authentication (login, register, OTP, QR)
    - ``/menu``      — Menu item CRUD operations
    - ``/slots``     — Time slot management
    - ``/orders``    — Order creation, payment, cancellation
    - ``/tokens``    — Token generation and tracking
    - ``/queue``     — Real-time queue management
    - ``/ws``        — WebSocket for live queue updates
    - ``/analytics`` — ML-based analytics and forecasting
"""

from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import text
import sys
import asyncio
import traceback

# FIX: Windows compatibility for asyncpg
if sys.platform == 'win32':
    asyncio.set_event_loop_policy(asyncio.WindowsSelectorEventLoopPolicy())

from app.database import engine, Base, get_db
from app.routers import auth, menu, slots, orders, tokens, queue, websockets, analytics


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application lifespan handler — runs once at startup and once at shutdown.

    On startup: creates all database tables if they don't exist and starts
    the APScheduler for automatic daily slot creation.
    """
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
        # Lightweight column migrations for existing databases
        # (create_all can't ALTER tables). Idempotent — safe on every boot.
        if conn.dialect.name == "postgresql":
            await conn.execute(text(
                "ALTER TABLE orders ADD COLUMN IF NOT EXISTS "
                "razorpay_order_id VARCHAR(100)"
            ))
            await conn.execute(text(
                "CREATE UNIQUE INDEX IF NOT EXISTS ix_orders_razorpay_order_id "
                "ON orders (razorpay_order_id)"
            ))
            # FK + composite indexes (create_all doesn't add these to
            # existing tables)
            for stmt in (
                "CREATE INDEX IF NOT EXISTS ix_orders_slot_status ON orders (slot_id, status)",
                "CREATE INDEX IF NOT EXISTS ix_order_items_order_id ON order_items (order_id)",
                "CREATE INDEX IF NOT EXISTS ix_order_items_menu_item_id ON order_items (menu_item_id)",
                "CREATE INDEX IF NOT EXISTS ix_tokens_order_id ON tokens (order_id)",
            ):
                await conn.execute(text(stmt))

    # Start Scheduler for Automatic Slot Creation
    from app.utils.scheduler import start_scheduler
    start_scheduler()

    yield


app = FastAPI(title="Smart Cafeteria Backend", lifespan=lifespan)

import os

ALLOWED_ORIGINS = os.getenv("ALLOWED_ORIGINS", "").split(",") if os.getenv("ALLOWED_ORIGINS") else []
ALLOWED_ORIGINS += [
    "http://localhost:5173",
    "http://127.0.0.1:5173",
    "http://localhost:8000",
    "http://127.0.0.1:8000",
    "http://localhost:5000",
    "http://127.0.0.1:5000",
    "https://amrita-canteen-a441b.web.app",
    "https://amrita-canteen-a441b.firebaseapp.com",
    "https://smart-cafeteria-admin.web.app",
    "https://smart-cafeteria-admin.firebaseapp.com",
    "https://smart-cafeteria-app.web.app",
    "https://smart-cafeteria-app.firebaseapp.com",
    "https://smartcafeteria.admin.nkbuilds.live",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    """
    Global exception handler that catches unhandled errors.

    Logs the full traceback to stdout and returns a generic 500 JSON
    response (internals are never leaked to clients).

    Args:
        request (Request): The incoming HTTP request that caused the error.
        exc (Exception): The unhandled exception.

    Returns:
        JSONResponse: A 500 error response with a generic detail message.
    """
    error_msg = "".join(traceback.format_exception(None, exc, exc.__traceback__))
    print(f"🔥 GLOBAL EXCEPTION: {error_msg}")
    # Never leak internals to clients — tracebacks go to logs only
    return JSONResponse(
        status_code=500,
        content={"detail": "Internal Server Error"}
    )

app.include_router(auth.router)
app.include_router(menu.router)
app.include_router(slots.router)
app.include_router(orders.router)
app.include_router(tokens.router)
app.include_router(queue.router)
app.include_router(websockets.router)
app.include_router(analytics.router)

@app.get("/")
async def health(db=Depends(get_db)):
    """
    Health check endpoint.

    Verifies the process is up AND the database is reachable — returns 503
    if the DB check fails so load balancers/uptime monitors can detect it.

    Returns:
        dict: ``{"status": "OK"}`` when healthy, 503 otherwise.
    """
    try:
        await db.execute(text("SELECT 1"))
    except Exception:
        return JSONResponse(status_code=503, content={"status": "DB_UNAVAILABLE"})
    return {"status": "OK"}