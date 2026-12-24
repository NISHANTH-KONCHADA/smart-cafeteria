
import pandas as pd
import numpy as np
from sklearn.ensemble import RandomForestRegressor
from sklearn.preprocessing import LabelEncoder
from datetime import datetime, timedelta, date, time
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func

from app.models.models import Order, OrderItem, MenuItem, Slot, MealType
from app.models.models import OrderStatus


def _slot_time_to_meal_types(start_time: time) -> list:
    """Return the meal types appropriate for the given slot start_time."""
    total_min = start_time.hour * 60 + start_time.minute
    if 450 <= total_min <= 600:       # 7:30 – 10:00
        return [MealType.BREAKFAST, MealType.ALL_DAY]
    elif 720 <= total_min <= 900:     # 12:00 – 15:00
        return [MealType.LUNCH, MealType.ALL_DAY]
    elif 1080 <= total_min <= 1200:   # 18:00 – 20:00
        return [MealType.BREAKFAST, MealType.LUNCH, MealType.DINNER, MealType.ALL_DAY]
    else:
        return [MealType.ALL_DAY]


class ForecastingService:
    def __init__(self):
        self.model = RandomForestRegressor(n_estimators=100, random_state=42)
        self.is_trained = False
        # Store item→meal_type map for filtering at predict time
        self.item_meal_type: dict[int, str] = {}

    async def train_model(self, db: AsyncSession):
        """
        Train the RandomForest model on historical order data.
        Features: day_of_week, hour_of_day, item_id
        Target: quantity_sold
        """
        print("Training Forecasting Model (RandomForest)...")

        # 1. Fetch Training Data
        query = select(
            Order.created_at,
            Order.slot_id,
            Slot.start_time,
            OrderItem.menu_item_id,
            OrderItem.quantity
        ).join(
            OrderItem, Order.id == OrderItem.order_id
        ).join(
            Slot, Order.slot_id == Slot.id
        ).where(
            Order.status != OrderStatus.CANCELLED,
            Order.slot_id.isnot(None)
        )

        result = await db.execute(query)
        data = result.all()

        # Fetch item meal types for filtering
        items_res = await db.execute(select(MenuItem.id, MenuItem.meal_type))
        for iid, mtype in items_res.all():
            self.item_meal_type[iid] = mtype.value if mtype else "ALL_DAY"

        if not data or len(data) < 5:
            print("Not enough data. Using Dummy Data for Demo.")
            self._train_dummy()
            return

        df = pd.DataFrame(data, columns=['created_at', 'slot_id', 'start_time', 'item_id', 'quantity'])

        # Feature Engineering
        df['date'] = pd.to_datetime(df['created_at']).dt.date
        df['day_of_week'] = pd.to_datetime(df['created_at']).dt.dayofweek
        df['hour_of_day'] = df['start_time'].apply(
            lambda t: t.hour if t is not None else 12
        )

        # Group: date + slot + item → sum quantity
        df_grouped = df.groupby(
            ['date', 'slot_id', 'item_id', 'day_of_week', 'hour_of_day']
        )['quantity'].sum().reset_index()

        X = df_grouped[['day_of_week', 'hour_of_day', 'item_id']]
        y = df_grouped['quantity']

        try:
            self.model.fit(X, y)
            self.is_trained = True
            print(f"✅ RandomForest Model Trained on {len(y)} samples.")
        except Exception as e:
            print(f"Training Failed: {e}")
            self._train_dummy()

    def _train_dummy(self):
        """Fallback: train on synthetic data."""
        X_dummy = [
            [0, 8,  1], [0, 8,  2], [0, 13, 3],
            [1, 8,  1], [1, 13, 3], [4, 8,  2],
            [4, 13, 4], [2, 19, 1], [2, 19, 3]
        ]
        y_dummy = [10, 5, 12, 11, 14, 8, 9, 15, 13]
        self.model.fit(X_dummy, y_dummy)
        self.is_trained = True
        print("Dummy RandomForest Model Trained.")

    async def predict_next_days(self, db: AsyncSession, days=1):
        """
        Predict demand for all items per slot for the next 'days'.
        Filters items by meal_type matching the slot time.
        """
        if not self.is_trained:
            await self.train_model(db)

        predictions = []

        start_date = date.today() + timedelta(days=1)
        target_dates = [start_date + timedelta(days=i) for i in range(days)]

        # Fetch unique slot time signatures
        slots_res = await db.execute(select(Slot))
        all_slots = slots_res.scalars().all()

        items_res = await db.execute(select(MenuItem).where(MenuItem.is_available == True))
        items = items_res.scalars().all()

        if not all_slots:
            return []

        unique_times = {}
        for s in all_slots:
            if s.start_time not in unique_times:
                unique_times[s.start_time] = s

        for d in target_dates:
            day_of_week = d.weekday()

            for start_time, slot in unique_times.items():
                hour_of_day = start_time.hour
                allowed_types = _slot_time_to_meal_types(start_time)
                allowed_type_vals = [mt.value for mt in allowed_types]

                for item in items:
                    # Skip items that don't belong to this meal period
                    item_mt = self.item_meal_type.get(item.id, "ALL_DAY")
                    if item_mt not in allowed_type_vals:
                        continue

                    X_pred = np.array([[day_of_week, hour_of_day, item.id]])
                    predicted_qty = max(1, int(self.model.predict(X_pred)[0]))

                    # Dynamic buffer: based on heuristic variance proxy
                    # Higher for main course, lower for snacks/beverages
                    buffer_pct = 0.25 if item.category.value == "MAIN_COURSE" else 0.15
                    buffer = int(predicted_qty * buffer_pct)

                    predictions.append({
                        "date": d,
                        "slot_time": f"{start_time}",
                        "item_name": item.name,
                        "item_category": item.category.value,
                        "meal_type": item_mt,
                        "predicted_orders": predicted_qty,
                        "buffer_recommendation": predicted_qty + buffer,
                    })

        return predictions

# Singleton Instance
forecaster = ForecastingService()
