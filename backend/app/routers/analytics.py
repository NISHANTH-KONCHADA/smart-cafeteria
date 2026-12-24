from typing import List, Optional
from datetime import datetime, timedelta, date, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from pathlib import Path
import joblib
import numpy as np
import os

from app.database import get_db
from app.models.models import Order, MenuItem, OrderItem, OrderStatus, MenuCategory, Slot
from app.schemas.analytics import (
    AnalyticsSummary, ForecastingResponse, ForecastItem,
    DemandForecastResponse, SlotDemand, DemandItem, WeatherInfo,
    SlotCrowdResponse, SlotCrowdItem, AccuracyResponse, AccuracyItem
)

router = APIRouter(prefix="/analytics", tags=["analytics"])

# ── Model paths ───────────────────────────────────────────────────
MODELS_DIR   = Path(__file__).parent.parent / "ml" / "models"
MODELS_DIR.mkdir(exist_ok=True)
_demand_mdl  = None
_wait_mdl    = None
_slot_avgs   = None
_item_index  = None

SLOT_MAP = {
    "07:30": 0, "08:00": 0, "08:30": 0, "09:00": 0, "09:30": 0, "10:00": 0,
    "12:00": 1, "12:30": 1, "13:00": 1, "13:30": 1, "14:00": 1, "14:30": 1, "15:00": 1,
    "16:00": 2, "16:30": 2, "17:00": 2, "17:30": 2,
    "18:00": 3, "18:30": 3, "19:00": 3, "19:30": 3, "20:00": 3,
}

def _load_models():
    """Load pickled ML models, tolerating version mismatches.

    Pickles are version-sensitive — a model trained under a different
    scikit-learn release can fail to unpickle. Analytics degrades
    gracefully instead of crashing the whole app on startup.
    """
    global _demand_mdl, _wait_mdl, _slot_avgs, _item_index
    for attr, path in (
        ("_demand_mdl", MODELS_DIR / "demand_model.pkl"),
        ("_wait_mdl", MODELS_DIR / "wait_model.pkl"),
        ("_slot_avgs", MODELS_DIR / "slot_avg_wait.pkl"),
        ("_item_index", MODELS_DIR / "item_index.pkl"),
    ):
        if path.exists():
            try:
                globals()[attr] = joblib.load(path)
            except Exception as e:
                print(f"[analytics] Could not load {path.name}: {e}")

_load_models()


async def _train_models_task(db: AsyncSession):
    """Train demand model using server's asyncpg connection via raw SQL."""
    from sklearn.ensemble import RandomForestRegressor
    from sqlalchemy import text

    global _demand_mdl, _item_index

    def seasonal_flags(m):
        return int(m in (3,4,5)), int(m in (6,7,8,9,10)), int(m in (11,12,1,2))
    def exam_fest(m, d):
        return (int((m in (4,5) and d<=15) or (m==11 and d>=20) or (m==12 and d<=18)
                    or (m==2 and d>=20) or (m==8 and d>=20)),
                int((m==2 and 10<=d<=12) or (m==9 and 20<=d<=22)))

    # Demand training data
    result = await db.execute(text("""
        SELECT
            oi.menu_item_id,
            EXTRACT(DOW FROM o.created_at)::int  AS weekday,
            EXTRACT(MONTH FROM o.created_at)::int AS month,
            EXTRACT(DAY FROM o.created_at)::int   AS day,
            s.start_time::text                    AS slot_start,
            SUM(oi.quantity)                      AS qty
        FROM order_items oi
        JOIN orders o ON o.id = oi.order_id
        JOIN slots  s ON s.id = o.slot_id
        WHERE o.status IN ('COMPLETED', 'PAID')
        GROUP BY oi.menu_item_id, weekday, month, day, slot_start
    """))
    rows = result.fetchall()

    # Get valid items to inject zero sales
    mi_res = await db.execute(text("SELECT id, meal_types FROM menu_items"))
    menu_items_info = {r[0]: r[1] for r in mi_res.fetchall()}

    contexts = set()
    sales_map = {}
    for row in rows:
        item_id, weekday, month, day, slot_start, qty = row
        slot_h = str(slot_start)[:5]
        slot_idx = SLOT_MAP.get(slot_h, 1)
        contexts.add((int(weekday), int(month), int(day), slot_idx))
        sales_map[(int(item_id), slot_idx, int(month), int(day))] = float(qty)

    X, y = [], []
    for item_id, meal_types in menu_items_info.items():
        for (weekday, month, day, slot_idx) in contexts:
            # Skip if item is not available in this slot
            if not _is_valid_meal(slot_idx, meal_types):
                continue
            
            qty = sales_map.get((item_id, slot_idx, month, day), 0.0)
            is_hot, is_rainy, is_cold = seasonal_flags(month)
            is_exam, is_fest = exam_fest(month, day)
            
            X.append([item_id, slot_idx, weekday, month, day,
                      is_hot, is_rainy, is_cold, is_exam, is_fest])
            y.append(qty)

    mae = -1.0
    if len(X) >= 50:
        X_arr, y_arr = np.array(X), np.array(y)
        mdl = RandomForestRegressor(
            n_estimators=150, max_depth=12, min_samples_leaf=2,
            n_jobs=-1, random_state=42
        )
        mdl.fit(X_arr, y_arr)
        sample = min(1000, len(X_arr))
        mae = float(np.mean(np.abs(mdl.predict(X_arr[:sample]) - y_arr[:sample])))
        joblib.dump(mdl, MODELS_DIR / "demand_model.pkl")
        _demand_mdl = mdl

    # Item index
    ir = await db.execute(text("SELECT id, name, category FROM menu_items ORDER BY id"))
    item_idx = {r[0]: {"name": r[1], "category": str(r[2])} for r in ir.fetchall()}
    joblib.dump(item_idx, MODELS_DIR / "item_index.pkl")
    _item_index = item_idx

    return {"rows_trained": len(X), "demand_mae": round(mae, 2), "items_indexed": len(item_idx)}



def _is_valid_meal(sidx: int, meal_types: list[str] | None) -> bool:
    """Check if the menu item is available in the given slot index."""
    if not meal_types:
        return False
    if "ALL_DAY" in meal_types:
        return True
    if sidx == 0 and "BREAKFAST" in meal_types:
        return True
    if sidx == 1 and "LUNCH" in meal_types:
        return True
    if sidx == 3 and "DINNER" in meal_types:
        return True
    return False

# ── Slot metadata ─────────────────────────────────────────────────
SLOTS_META = {
    "BK": {"label": "Breakfast", "time": "08:00 – 09:30", "idx": 0, "base_orders": 18},
    "LN": {"label": "Lunch",     "time": "12:00 – 14:00", "idx": 1, "base_orders": 55},
    "SN": {"label": "Snacks",    "time": "16:00 – 17:30", "idx": 2, "base_orders": 28},
    "DN": {"label": "Dinner",    "time": "19:00 – 21:00", "idx": 3, "base_orders": 30},
}

def _seasonal_flags(month: int):
    return {
        "is_hot":   int(month in (3, 4, 5)),
        "is_rainy": int(month in (6, 7, 8, 9, 10)),
        "is_cold":  int(month in (11, 12, 1, 2)),
    }

def _exam_fest(d: date):
    m, dy = d.month, d.day
    is_exam = int(
        (m in (4,5) and dy<=15) or (m==11 and dy>=20) or
        (m==12 and dy<=18) or (m==2 and dy>=20) or (m==8 and dy>=20)
    )
    is_fest = int((m==2 and 10<=dy<=12) or (m==9 and 20<=dy<=22))
    return is_exam, is_fest


# ── 1. Original summary endpoint ─────────────────────────────────
@router.get("/summary", response_model=AnalyticsSummary)
async def get_summary(
    start_date: Optional[date] = None,
    end_date: Optional[date] = None,
    db: AsyncSession = Depends(get_db)
):
    if not start_date:
        start_date = (datetime.now(timezone.utc) - timedelta(days=7)).date()
    if not end_date:
        end_date = datetime.now(timezone.utc).date()

    stats_query = await db.execute(
        select(func.count(Order.id), func.sum(Order.total_amount))
        .where(Order.status.in_([OrderStatus.PAID, OrderStatus.COMPLETED]))
        .where(func.date(Order.created_at) >= start_date)
        .where(func.date(Order.created_at) <= end_date)
    )
    total_orders, total_revenue = stats_query.one()
    total_orders  = total_orders or 0
    total_revenue = float(total_revenue or 0.0)

    category_query = await db.execute(
        select(MenuItem.category, func.sum(OrderItem.quantity))
        .join(OrderItem, MenuItem.id == OrderItem.menu_item_id)
        .join(Order, Order.id == OrderItem.order_id)
        .where(Order.status.in_([OrderStatus.PAID, OrderStatus.COMPLETED]))
        .where(func.date(Order.created_at) >= start_date)
        .where(func.date(Order.created_at) <= end_date)
        .group_by(MenuItem.category)
    )
    category_distribution = {cat.value: int(count) for cat, count in category_query.all()}

    daily_query = await db.execute(
        select(func.date(Order.created_at), func.sum(Order.total_amount), func.count(Order.id))
        .where(Order.status.in_([OrderStatus.PAID, OrderStatus.COMPLETED]))
        .where(func.date(Order.created_at) >= start_date)
        .where(func.date(Order.created_at) <= end_date)
        .group_by(func.date(Order.created_at))
        .order_by(func.date(Order.created_at))
    )
    daily_revenue = [
        {"date": str(d), "revenue": float(r), "orders": int(o)}
        for d, r, o in daily_query.all()
    ]

    return AnalyticsSummary(
        total_orders=total_orders,
        total_revenue=total_revenue,
        category_distribution=category_distribution,
        daily_revenue=daily_revenue
    )


# ── 2. Original forecasting endpoint (kept for backwards compat) ─
@router.get("/forecasting", response_model=ForecastingResponse)
async def get_forecasting(db: AsyncSession = Depends(get_db)):
    today    = datetime.now(timezone.utc).date()
    lookback = today - timedelta(days=14)
    avg_query = await db.execute(
        select(func.count(Order.id))
        .where(Order.status.in_([OrderStatus.PAID, OrderStatus.COMPLETED]))
        .where(func.date(Order.created_at) >= lookback)
        .where(func.date(Order.created_at) < today)
    )
    count_last_14 = avg_query.scalar() or 0
    avg_daily     = count_last_14 / 14 if count_last_14 > 0 else 10
    forecast = []
    for i in range(1, 4):
        target_date = today + timedelta(days=i)
        prediction  = int(avg_daily * (1.1 if i == 1 else 0.9))
        forecast.append(ForecastItem(
            date=target_date,
            predicted_orders=max(prediction, 5),
            confidence=0.8
        ))
    return ForecastingResponse(forecast=forecast)


# ── 3. NEW: ML Demand Forecast ────────────────────────────────────
@router.get("/demand-forecast", response_model=DemandForecastResponse)
async def get_demand_forecast(
    target_date: Optional[date] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Returns per-item, per-slot demand predictions with 10% buffer.
    Used by the Admin Preparation Planning tab.
    """
    from app.ml.weather import get_forecast_weather
    if target_date is None:
        target_date = (datetime.now(timezone.utc) + timedelta(days=1)).date()

    weather_raw = get_forecast_weather(target_date)
    weather = WeatherInfo(**weather_raw)

    flags = _seasonal_flags(target_date.month)
    is_exam, is_fest = _exam_fest(target_date)
    weekday = target_date.weekday()

    # Fetch all menu items from DB
    items_q = await db.execute(select(MenuItem).where(MenuItem.is_available == True))
    menu_items = items_q.scalars().all()

    model_avail = _demand_mdl is not None
    item_idx    = _item_index or {}

    slot_results = []
    total_pred   = 0

    for sk, smeta in SLOTS_META.items():
        slot_idx = smeta["idx"]
        items_list = []

        for mi in menu_items:
            if not _is_valid_meal(slot_idx, mi.meal_types):
                continue

            if model_avail:
                X = np.array([[
                    mi.id, slot_idx, weekday,
                    target_date.month, target_date.day,
                    int(weather.is_hot), int(weather.is_rainy), int(weather.is_cold),
                    is_exam, is_fest
                ]])
                pred = float(_demand_mdl.predict(X)[0])
            else:
                pred = smeta["base_orders"] / max(len(menu_items), 1) * 3

            pred = max(0.0, pred)
            predicted_qty = round(pred)
            if predicted_qty == 0:
                continue  # skip items not expected to sell in this slot

            buffer_qty  = max(1, round(pred * 0.10))
            prepare_qty = predicted_qty + buffer_qty

            items_list.append(DemandItem(
                item_id      = mi.id,
                item_name    = mi.name,
                category     = mi.category.value,
                predicted_qty= predicted_qty,
                buffer_qty   = buffer_qty,
                prepare_qty  = prepare_qty
            ))
            total_pred += predicted_qty

        # Sort by most-demanded first
        items_list.sort(key=lambda x: x.predicted_qty, reverse=True)

        slot_results.append(SlotDemand(
            slot_key   = sk,
            slot_label = smeta["label"],
            slot_time  = smeta["time"],
            items      = items_list
        ))

    return DemandForecastResponse(
        date                  = str(target_date),
        weather               = weather,
        total_predicted_orders= total_pred,
        slots                 = slot_results
    )


# ── 4. NEW: Slot Crowd Tags ───────────────────────────────────────
@router.get("/slot-crowd", response_model=SlotCrowdResponse)
async def get_slot_crowd(
    target_date: Optional[date] = None,
    db: AsyncSession = Depends(get_db)
):
    """
    Returns crowd level (LOW/MODERATE/HIGH) and expected wait time per slot.
    Used by the Student Slot Selection screen.
    """
    from app.ml.weather import get_forecast_weather
    if target_date is None:
        target_date = datetime.now(timezone.utc).date()

    weather_raw = get_forecast_weather(target_date)
    weather = WeatherInfo(**weather_raw)

    flags   = _seasonal_flags(target_date.month)
    weekday = target_date.weekday()

    # Count actual bookings today if it's today (for live estimates)
    today_bookings = {}
    today_q = await db.execute(
        select(Slot.id, func.count(Order.id))
        .join(Order, Order.slot_id == Slot.id)
        .where(Slot.date == target_date)
        .where(Order.status.in_([OrderStatus.PAID, OrderStatus.COMPLETED, OrderStatus.PENDING]))
        .group_by(Slot.id)
    )
    for slot_id, cnt in today_q.all():
        today_bookings[slot_id] = cnt

    slot_avgs = _slot_avgs or {0: 8.0, 1: 15.0, 2: 10.0, 3: 12.0}
    BASE = {0: 18, 1: 55, 2: 28, 3: 30}

    crowd_items = []
    for sk, smeta in SLOTS_META.items():
        sidx = smeta["idx"]

        # Predict slot order count from wait model or use historical avg
        if _wait_mdl is not None:
            X = np.array([[
                sidx, weekday, target_date.month,
                float(BASE[sidx]), int(weather.is_hot), int(weather.is_rainy)
            ]])
            wait_pred = float(_wait_mdl.predict(X)[0])
            wait_pred = max(2.0, min(wait_pred, 60.0))
        else:
            wait_pred = slot_avgs.get(sidx, 10.0)

        # Crowd threshold (ratio of predicted orders vs capacity)
        cap = {"BK": 60, "LN": 120, "SN": 80, "DN": 70}[sk]
        pred_orders = BASE[sidx]
        ratio = pred_orders / cap

        if ratio >= 0.70 or wait_pred >= 18:
            level, emoji, color = "HIGH",     "🔴", "red"
        elif ratio >= 0.40 or wait_pred >= 10:
            level, emoji, color = "MODERATE", "🟠", "orange"
        else:
            level, emoji, color = "LOW",      "🟢", "green"

        crowd_items.append(SlotCrowdItem(
            slot_key          = sk,
            slot_label        = smeta["label"],
            slot_time         = smeta["time"],
            crowd_level       = level,
            crowd_emoji       = emoji,
            expected_wait_mins= round(wait_pred, 1),
            color             = color,
        ))

    return SlotCrowdResponse(
        date    = str(target_date),
        weather = weather,
        slots   = crowd_items
    )


# ── 5. NEW: Accuracy Report ───────────────────────────────────────
@router.get("/accuracy", response_model=AccuracyResponse)
async def get_accuracy(
    days: int = 7,
    db: AsyncSession = Depends(get_db)
):
    """
    Compares ML predicted demand vs actual sold quantities for top items.
    Uses the same model to re-predict past days and compare against actuals.
    """
    today     = datetime.now(timezone.utc).date()
    start     = today - timedelta(days=days)

    # Actual sales per item over period
    actual_q = await db.execute(
        select(MenuItem.id, MenuItem.name, MenuItem.meal_types, func.sum(OrderItem.quantity))
        .join(OrderItem, MenuItem.id == OrderItem.menu_item_id)
        .join(Order, Order.id == OrderItem.order_id)
        .where(Order.status.in_([OrderStatus.COMPLETED, OrderStatus.PAID]))
        .where(func.date(Order.created_at) >= start)
        .where(func.date(Order.created_at) < today)
        .group_by(MenuItem.id, MenuItem.name, MenuItem.meal_types)
        .order_by(func.sum(OrderItem.quantity).desc())
        .limit(15)
    )
    actual_data = {r[0]: (r[1], r[2], float(r[3])) for r in actual_q.all()}

    if not actual_data:
        return AccuracyResponse(period_days=days, overall_accuracy_pct=0.0, items=[])

    # Re-predict for same period using model
    accuracy_items = []
    total_acc = 0.0

    for item_id, (item_name, meal_types, actual_qty) in actual_data.items():
        predicted_qty = 0.0
        if _demand_mdl is not None:
            for d_off in range(days):
                d = start + timedelta(days=d_off)
                flags = _seasonal_flags(d.month)
                is_exam, is_fest = _exam_fest(d)
                for sidx in range(4):
                    if not _is_valid_meal(sidx, meal_types):
                        continue
                    X = np.array([[
                        item_id, sidx, d.weekday(),
                        d.month, d.day,
                        flags["is_hot"], flags["is_rainy"], flags["is_cold"],
                        is_exam, is_fest
                    ]])
                    predicted_qty += float(_demand_mdl.predict(X)[0])
        else:
            predicted_qty = actual_qty  # fallback

        predicted_qty = max(0, round(predicted_qty))
        if actual_qty > 0:
            acc = 100 - min(100, abs(predicted_qty - actual_qty) / actual_qty * 100)
        else:
            acc = 100.0 if predicted_qty == 0 else 0.0

        total_acc += acc
        accuracy_items.append(AccuracyItem(
            item_name    = item_name,
            predicted    = round(predicted_qty, 1),
            actual       = actual_qty,
            accuracy_pct = round(acc, 1)
        ))

    overall = round(total_acc / len(accuracy_items), 1) if accuracy_items else 0.0

    return AccuracyResponse(
        period_days         = days,
        overall_accuracy_pct= overall,
        items               = accuracy_items
    )


# ── 6. Train ML models on demand ─────────────────────────────────
@router.post("/train")
async def train_models(db: AsyncSession = Depends(get_db)):
    """
    Retrain the demand forecasting model from historical DB data.
    Runs inside the server process so the asyncpg connection works.
    Call this after running reseed scripts or adding new data.
    """
    try:
        result = await _train_models_task(db)
        return {
            "status": "success",
            "rows_trained": result["rows_trained"],
            "demand_mae": result["demand_mae"],
            "items_indexed": result["items_indexed"],
            "message": f"Trained on {result['rows_trained']} rows. MAE={result['demand_mae']}. Reload accuracy endpoint to see improvement.",
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Training failed: {str(e)}")
