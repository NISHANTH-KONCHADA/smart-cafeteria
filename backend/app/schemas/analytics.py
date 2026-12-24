from pydantic import BaseModel
from typing import List, Dict, Any, Optional
from datetime import date


class AnalyticsSummary(BaseModel):
    total_orders: int
    total_revenue: float
    category_distribution: Dict[str, int]
    daily_revenue: List[Dict[str, Any]]


class ForecastItem(BaseModel):
    date: date
    predicted_orders: int
    confidence: float


class ForecastingResponse(BaseModel):
    forecast: List[ForecastItem]


# ── New ML schemas ────────────────────────────────────────────────

class WeatherInfo(BaseModel):
    temp_c: float
    condition: str
    is_hot: bool
    is_rainy: bool
    is_cold: bool


class DemandItem(BaseModel):
    item_id: int
    item_name: str
    category: str
    predicted_qty: int
    buffer_qty: int         # 10% extra buffer
    prepare_qty: int        # predicted + buffer


class SlotDemand(BaseModel):
    slot_key: str           # BK / LN / SN / DN
    slot_label: str         # Breakfast / Lunch / Snacks / Dinner
    slot_time: str          # "08:00 – 09:30"
    items: List[DemandItem]


class DemandForecastResponse(BaseModel):
    date: str
    weather: WeatherInfo
    total_predicted_orders: int
    slots: List[SlotDemand]


class SlotCrowdItem(BaseModel):
    slot_key: str
    slot_label: str
    slot_time: str
    crowd_level: str        # LOW / MODERATE / HIGH
    crowd_emoji: str        # 🟢 / 🟠 / 🔴
    expected_wait_mins: float
    color: str              # green / orange / red


class SlotCrowdResponse(BaseModel):
    date: str
    weather: WeatherInfo
    slots: List[SlotCrowdItem]


class AccuracyItem(BaseModel):
    item_name: str
    predicted: float
    actual: float
    accuracy_pct: float     # 0-100


class AccuracyResponse(BaseModel):
    period_days: int
    overall_accuracy_pct: float
    items: List[AccuracyItem]
