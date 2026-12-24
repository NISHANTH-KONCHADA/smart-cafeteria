"""
app/ml/train.py  (asyncpg version — works with Supabase Transaction Pooler)

Usage:
    cd smart-cafeteria-backend
    python app/ml/train.py
"""
import os
import sys
import joblib
import asyncio
import numpy as np
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent.parent))

from sqlalchemy import text
from app.database import AsyncSessionLocal

MODELS_DIR = Path(__file__).parent / "models"
MODELS_DIR.mkdir(exist_ok=True)

# Maps slot start_time HH:MM → slot_idx (0=BK, 1=LN, 2=SN, 3=DN)
SLOT_MAP = {
    # Breakfast: 7:30 – 10:00  → slot_idx 0
    "07:30": 0, "08:00": 0, "08:30": 0, "09:00": 0, "09:30": 0, "10:00": 0,
    # Lunch: 12:00 – 15:00    → slot_idx 1
    "12:00": 1, "12:30": 1, "13:00": 1, "13:30": 1, "14:00": 1, "14:30": 1, "15:00": 1,
    # Snacks: 16:00 – 17:30   → slot_idx 2
    "16:00": 2, "16:30": 2, "17:00": 2, "17:30": 2,
    # Dinner: 18:00 – 20:00   → slot_idx 3
    "18:00": 3, "18:30": 3, "19:00": 3, "19:30": 3, "20:00": 3,
}
SLOT_NAMES = {0: "BK", 1: "LN", 2: "SN", 3: "DN"}


def seasonal_flags(month: int):
    return int(month in (3,4,5)), int(month in (6,7,8,9,10)), int(month in (11,12,1,2))


def exam_fest(month: int, day: int):
    is_exam = int(
        (month in (4,5) and day <= 15) or (month==11 and day>=20) or
        (month==12 and day<=18) or (month==2 and day>=20) or (month==8 and day>=20)
    )
    is_fest = int((month==2 and 10<=day<=12) or (month==9 and 20<=day<=22))
    return is_exam, is_fest


async def fetch_training_data():
    async with AsyncSessionLocal() as db:
        result = await db.execute(text("""
            SELECT
                oi.menu_item_id,
                EXTRACT(DOW FROM o.created_at)::int  AS weekday,
                EXTRACT(MONTH FROM o.created_at)::int AS month,
                EXTRACT(DAY FROM o.created_at)::int   AS day,
                COALESCE(s.start_time::text, '12:00') AS slot_start,
                SUM(oi.quantity)                       AS qty_sold
            FROM order_items oi
            JOIN orders o  ON o.id  = oi.order_id
            JOIN slots  s  ON s.id  = o.slot_id
            WHERE o.status IN ('COMPLETED', 'PAID')
              AND o.created_at >= NOW() - INTERVAL '2 years'
            GROUP BY oi.menu_item_id, weekday, month, day, slot_start
        """))
        rows = result.fetchall()
        print(f"   Loaded {len(rows):,} training rows")
        return rows


async def fetch_token_data():
    async with AsyncSessionLocal() as db:
        result = await db.execute(text("""
            SELECT
                EXTRACT(DOW FROM o.created_at)::int          AS weekday,
                EXTRACT(MONTH FROM o.created_at)::int        AS month,
                COALESCE(s.start_time::text, '12:00')        AS slot_start,
                EXTRACT(EPOCH FROM (t.served_time - t.arrival_time))/60::float AS wait_mins,
                COUNT(o2.id) OVER (PARTITION BY s.id)        AS slot_order_count
            FROM tokens t
            JOIN orders o  ON o.id  = t.order_id
            JOIN slots  s  ON s.id  = o.slot_id
            LEFT JOIN orders o2 ON o2.slot_id = s.id
            WHERE t.status = 'SERVED'
              AND t.arrival_time IS NOT NULL
              AND t.served_time  IS NOT NULL
              AND t.served_time  > t.arrival_time
              AND EXTRACT(EPOCH FROM (t.served_time - t.arrival_time)) BETWEEN 60 AND 3600
            LIMIT 50000
        """))
        rows = result.fetchall()
        print(f"   Loaded {len(rows):,} token rows")
        return rows


async def fetch_item_index():
    async with AsyncSessionLocal() as db:
        result = await db.execute(text("SELECT id, name, category FROM menu_items ORDER BY id"))
        return {r[0]: {"name": r[1], "category": str(r[2])} for r in result.fetchall()}


def train_demand_model(rows):
    from sklearn.ensemble import RandomForestRegressor
    print("\n[1/2] Training DEMAND model (RandomForest)...")

    X, y = [], []
    for row in rows:
        item_id, weekday, month, day, slot_start, qty = row
        slot_h = str(slot_start)[:5]
        slot_idx = SLOT_MAP.get(slot_h, 1)
        is_hot, is_rainy, is_cold = seasonal_flags(int(month))
        is_exam, is_fest = exam_fest(int(month), int(day))
        X.append([int(item_id), slot_idx, int(weekday), int(month), int(day),
                  is_hot, is_rainy, is_cold, is_exam, is_fest])
        y.append(float(qty))

    X, y = np.array(X), np.array(y)
    model = RandomForestRegressor(n_estimators=150, max_depth=12, min_samples_leaf=2, n_jobs=-1, random_state=42)
    model.fit(X, y)

    sample_preds = model.predict(X[:min(1000, len(X))])
    mae = np.mean(np.abs(sample_preds - y[:min(1000, len(y))]))
    print(f"   Train MAE (sample): {mae:.2f}")

    path = MODELS_DIR / "demand_model.pkl"
    joblib.dump(model, path)
    print(f"   ✅ Saved → {path}")
    return model


def train_wait_model(rows):
    from sklearn.ensemble import GradientBoostingRegressor
    print("\n[2/2] Training WAIT TIME model (GradientBoosting)...")

    X, y = [], []
    slot_avgs: dict[int, list] = {}

    for row in rows:
        weekday, month, slot_start, wait_mins, slot_cnt = row
        slot_h = str(slot_start)[:5]
        slot_idx = SLOT_MAP.get(slot_h, 1)
        is_hot, is_rainy, _ = seasonal_flags(int(month))
        X.append([slot_idx, int(weekday), int(month), float(slot_cnt or 0), is_hot, is_rainy])
        y.append(float(wait_mins))
        slot_avgs.setdefault(slot_idx, []).append(float(wait_mins))

    if len(X) < 10:
        print("   Not enough token data — using defaults")
        defaults = {0: 8.0, 1: 15.0, 2: 10.0, 3: 12.0}
        joblib.dump(defaults, MODELS_DIR / "slot_avg_wait.pkl")
        return None

    X, y = np.array(X), np.array(y)
    model = GradientBoostingRegressor(n_estimators=100, random_state=42)
    model.fit(X, y)
    mae = np.mean(np.abs(model.predict(X[:min(500,len(X))]) - y[:min(500,len(y))]))
    print(f"   Train MAE: {mae:.2f} mins")

    joblib.dump(model, MODELS_DIR / "wait_model.pkl")
    print(f"   ✅ Saved wait model")

    slot_avg_final = {k: round(float(np.mean(v)), 1) for k, v in slot_avgs.items()}
    joblib.dump(slot_avg_final, MODELS_DIR / "slot_avg_wait.pkl")
    print(f"   ✅ Saved slot averages → {slot_avg_final}")
    return model


async def main():
    print("="*60)
    print("  Smart Cafeteria — ML Model Training (asyncpg)")
    print("="*60)

    training_rows = await fetch_training_data()
    token_rows = await fetch_token_data()
    item_index = await fetch_item_index()

    joblib.dump(item_index, MODELS_DIR / "item_index.pkl")
    print(f"\n   ✅ Item index saved ({len(item_index)} items)")

    if len(training_rows) < 50:
        print("⚠️  Not enough training data. Skipping demand model.")
    else:
        train_demand_model(training_rows)

    train_wait_model(token_rows)

    print("\n" + "="*60)
    print("  ✅ Training complete! Restart the FastAPI server to reload.")
    print("="*60)


if __name__ == "__main__":
    asyncio.run(main())
