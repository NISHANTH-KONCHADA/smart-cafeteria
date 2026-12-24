"""
Database Engine and Session Configuration.

Sets up the SQLAlchemy async engine for PostgreSQL (via asyncpg) and provides
the :func:`get_db` dependency for injecting database sessions into API routes.

The engine is configured with:
    - Connection pool pre-ping for reliability
    - Extended timeouts for cold-start database wake-up (Supabase free tier)
    - Disabled prepared statement caching for asyncpg compatibility
"""

from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession, async_sessionmaker
from sqlalchemy.orm import declarative_base
from app.config import settings

if not settings.DATABASE_URL:
    raise RuntimeError(
        "DATABASE_URL is not set. Copy .env.example to .env and fill in "
        "your Supabase connection string (see .env.example)."
    )

engine = create_async_engine(
    settings.DATABASE_URL,
    echo=False,
    pool_pre_ping=True,  # Test connections before using
    connect_args={
        "timeout": 60,  # Increased timeout for paused database wake-up
        "command_timeout": 60,
        "statement_cache_size": 0,  # Fix for asyncpg prepared statement errors
    }
)

AsyncSessionLocal = async_sessionmaker(
    engine,
    class_=AsyncSession,
    expire_on_commit=False
)

Base = declarative_base()


async def get_db():
    """
    Dependency to get a database session.

    Yields:
        AsyncSession: An asynchronous database session.
    """
    async with AsyncSessionLocal() as session:
        yield session