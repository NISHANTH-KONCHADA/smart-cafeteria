"""
Application Configuration Module.

Defines the :class:`Settings` class that reads configuration from environment
variables or ``.env`` file, with sensible defaults for local development.

Settings include:
    - Database connection (Supabase PostgreSQL)
    - JWT authentication (secret key, algorithm, token expiry)
    - Email service (SMTP via Gmail for OTP delivery)
    - OpenWeatherMap API (for weather-based analytics)
"""

from pydantic_settings import BaseSettings
from typing import Optional

class Settings(BaseSettings):
    """
    Application settings and configuration.

    Reads configuration from environment variables or defaults.
    """
    # Secrets have NO defaults — they must come from env vars / .env.
    # See .env.example for the required keys.
    DATABASE_URL: str = ""
    SECRET_KEY: str = ""
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    AVERAGE_SERVING_TIME_MINUTES: int = 5
    # Cancel unpaid PENDING orders after this many minutes (releases stock + slot capacity)
    ORDER_EXPIRY_MINUTES: int = 30


    # Email Settings
    MAIL_USERNAME: str = ""
    MAIL_PASSWORD: str = ""
    MAIL_FROM: str = ""
    MAIL_PORT: int = 587
    MAIL_SERVER: str = "smtp.gmail.com"
    MAIL_FROM_NAME: str = "Smart Cafeteria"
    # MAIL_STARTTLS: bool = True
    # MAIL_SSL_TLS: bool = False

    # OpenWeatherMap
    OPENWEATHER_API_KEY: str = ""
    CITY_NAME: str = "Coimbatore"

    # Admin / staff dashboard credentials (bootstrap logins for /auth/admin/login)
    ADMIN_EMAIL: str = ""
    ADMIN_PASSWORD: str = ""
    STAFF_EMAIL: str = ""
    STAFF_PASSWORD: str = ""

    # Razorpay payments — key_id is publishable, key_secret verifies signatures
    RAZORPAY_KEY_ID: str = ""
    RAZORPAY_KEY_SECRET: str = ""

    class Config:
        env_file = ".env"

settings = Settings()