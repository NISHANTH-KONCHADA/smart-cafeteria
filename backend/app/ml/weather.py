"""
app/ml/weather.py
Fetches current and forecast weather from OpenWeatherMap API.
"""
import requests
from datetime import date, timedelta
from typing import Optional

from app.config import settings

API_KEY  = settings.OPENWEATHER_API_KEY
CITY     = settings.CITY_NAME
BASE_URL = "https://api.openweathermap.org/data/2.5"


def _condition_flags(temp_c: float, weather_id: int) -> dict:
    """Turn raw weather data into boolean features the ML model uses."""
    is_rainy = 200 <= weather_id < 700          # thunderstorm / drizzle / rain / snow
    is_hot   = temp_c >= 30                      # ≥30°C counts as hot
    is_cold  = temp_c <= 18
    cond_str = (
        "Rainy" if is_rainy
        else "Hot & Sunny" if is_hot
        else "Cold" if is_cold
        else "Pleasant"
    )
    return {
        "temp_c":    round(temp_c, 1),
        "condition": cond_str,
        "is_hot":    is_hot,
        "is_rainy":  is_rainy,
        "is_cold":   is_cold,
    }


def get_today_weather() -> dict:
    """Return current weather for the configured city."""
    try:
        resp = requests.get(
            f"{BASE_URL}/weather",
            params={"q": CITY, "appid": API_KEY, "units": "metric"},
            timeout=5,
        )
        resp.raise_for_status()
        data = resp.json()
        temp = data["main"]["temp"]
        wid  = data["weather"][0]["id"]
        return _condition_flags(temp, wid)
    except Exception:
        # Safe fallback — Pleasant weather
        return {"temp_c": 28.0, "condition": "Pleasant",
                "is_hot": False, "is_rainy": False, "is_cold": False}


def get_forecast_weather(target_date: Optional[date] = None) -> dict:
    """
    Return forecasted weather for a given date (up to 5 days ahead).
    Falls back to today's weather if date is today or API fails.
    """
    if target_date is None or target_date == date.today():
        return get_today_weather()

    delta = (target_date - date.today()).days
    if delta < 0 or delta > 5:
        return get_today_weather()   # can't forecast that far

    try:
        resp = requests.get(
            f"{BASE_URL}/forecast",
            params={"q": CITY, "appid": API_KEY, "units": "metric", "cnt": 40},
            timeout=5,
        )
        resp.raise_for_status()
        entries = resp.json().get("list", [])

        target_str = target_date.isoformat()
        # Pick average of entries for that date
        matching = [e for e in entries if e["dt_txt"].startswith(target_str)]
        if matching:
            avg_temp = sum(e["main"]["temp"] for e in matching) / len(matching)
            wid = matching[len(matching)//2]["weather"][0]["id"]
            return _condition_flags(avg_temp, wid)
    except Exception:
        pass

    return get_today_weather()
