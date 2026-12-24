# User Guide — Smart Cafeteria System

## Overview
Smart Cafeteria is a digital cafeteria management system with three components:
- **Mobile App** (Students) — Browse menu, place orders, pay via Razorpay
- **Admin Dashboard** (Staff) — Manage menu, slots, queue, and analytics
- **Backend API** — FastAPI server handling all business logic

---

## 📱 Student Mobile App

### 1. Registration
- Open the app → Tap **Register**
- Enter your **name**, **email** (`@amrita.edu`), and **password**
- An OTP will be sent to your email → Enter the OTP to verify
- Account is created — you can now log in

### 2. Login
- Enter your registered **email** and **password**
- Tap **Sign In** → You're in!

### 3. Browsing the Menu
- The home screen shows today's available **time slots**
- Select a slot → The menu appears categorized by:
  - 🍪 **Snacks** | 🍗 **Main Course** | 🥤 **Beverages**
- Items show: name, price, and availability
- Tap **+** to add items to your cart

### 4. Placing an Order
- Tap the **Cart** icon to review your order
- Select the **number of people** dining
- Review the **Bill Summary** (item total, taxes)
- Tap **PAY TO PROCEED** → Razorpay opens
- Pay using UPI, Card, or Net Banking
- On success → A **Token** is generated with a QR code

### 5. Your Token
- After payment, you get a **Token Number**
- Show this token or the **QR code** at the counter
- The kitchen staff will scan/verify your token
- Track your order status: `PAID → PREPARING → READY → SERVED`

### 6. Order History
- View all past orders from the **history** section
- See details: items ordered, amount paid, date/time

---

## 💻 Admin Dashboard

### Access
- URL: `https://amrita-canteen-a441b.web.app`
- Login with admin credentials

### 1. Menu Management
- **Add items**: Enter name, price, category, quantity, meal type
- **Edit items**: Click the edit icon on any item
- **Delete items**: Click the trash icon
- **Meal types**: Assign items to Breakfast, Lunch, Dinner, or All Day

### 2. Slot Management
- **Create slots**: Set start time, end time, capacity, and date
- **Edit/Delete**: Modify existing slots as needed
- Slots auto-create daily via the scheduler

### 3. Queue Management (Real-Time)
- View live queue of orders via **WebSocket**
- **Mark as Preparing**: When kitchen starts cooking
- **Mark as Ready**: When food is ready for pickup
- **Mark as Served**: When student picks up food
- The queue updates in **real-time** — no page refresh needed

### 4. Walk-In Orders
- Process orders for students who walk in without the app
- Select items and create order directly from admin

### 5. Analytics Dashboard
- View **daily trends**: orders per slot, popular items
- **ML Forecasting**: Predicted demand for upcoming days
- **Revenue tracking**: Daily and weekly summaries

### 6. Order Restrictions
- Toggle the **advance booking restriction** on/off
- When enabled: Students cannot order within 20 minutes of slot start

---

## 🔧 Developer Setup

### Backend
```bash
cd smart-cafeteria-backend
python -m venv venv
source venv/bin/activate   # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```
API Docs: <a href="https://smart-cafe-backend-c8h7d7g4a2dpe8ck.malaysiawest-01.azurewebsites.net/docs" target="_blank">https://smart-cafe-backend-c8h7d7g4a2dpe8ck.malaysiawest-01.azurewebsites.net/docs</a>

### Admin Dashboard
```bash
cd smart-cafeteria-admin
npm install
npm run dev
```
Opens at: `http://localhost:5173`

### Mobile App
```bash
cd smart-cafeteria-frontend
flutter pub get
flutter run
```

### Running Tests
```bash
# Backend
cd smart-cafeteria-backend
pytest tests/ -v

# Admin
cd smart-cafeteria-admin
npm test

# Mobile
cd smart-cafeteria-frontend
flutter test
```

---

## 🌐 Deployment URLs

| Component | URL |
|---|---|
| Backend API | `https://smart-cafeteria-backend-eggub2chcmekdvex.centralindia-01.azurewebsites.net` |
| API Docs | `https://smart-cafeteria-backend-eggub2chcmekdvex.centralindia-01.azurewebsites.net/docs` |
| Admin Dashboard | `https://amrita-canteen-a441b.web.app` |
| Mobile App | Android APK (SmartCafeteria.apk) |
