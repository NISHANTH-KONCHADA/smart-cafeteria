# System Architecture — Smart Cafeteria

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLOUD INFRASTRUCTURE                      │
│                                                                   │
│  ┌──────────────────────┐         ┌──────────────────────────┐   │
│  │   Azure App Service   │         │   Firebase Hosting       │   │
│  │   (B1 Linux)          │         │   (Google Cloud)         │   │
│  │                       │         │                          │   │
│  │  ┌─────────────────┐  │         │  ┌────────────────────┐  │   │
│  │  │  FastAPI Backend │  │  HTTPS  │  │  React Admin       │  │   │
│  │  │  + Gunicorn      │◄─┼────────┼──┤  Dashboard         │  │   │
│  │  │  + Uvicorn       │  │  REST   │  │  (Vite + TS)       │  │   │
│  │  └────────┬─────────┘  │         │  └────────────────────┘  │   │
│  │           │             │         │                          │   │
│  └───────────┼─────────────┘         └──────────────────────────┘   │
│              │                                                       │
│              │ WebSocket (wss://)                                     │
│              │ REST API (https://)                                    │
│              │                                                       │
│  ┌───────────▼─────────────┐                                         │
│  │   Supabase PostgreSQL    │                                         │
│  │   (Cloud Database)       │                                         │
│  │   AWS ap-south-1         │                                         │
│  └──────────────────────────┘                                         │
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                         CLIENT DEVICES                                │
│                                                                       │
│  ┌──────────────────────┐              ┌──────────────────────────┐   │
│  │  📱 Flutter Mobile    │              │  💻 Admin Browser         │   │
│  │  App (Android APK)    │    HTTPS     │  (Chrome/Firefox)         │   │
│  │                       ├──────────►   │                           │   │
│  │  • Student Login      │   REST API   │  • Menu Management        │   │
│  │  • Browse Menu        │              │  • Slot Management        │   │
│  │  • Order + Pay        │              │  • Queue Management       │   │
│  │  • View Token         │              │  • Analytics Dashboard    │   │
│  │  • Razorpay SDK       │              │  • Real-time WebSocket    │   │
│  └──────────────────────┘              └──────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

## Component Breakdown

### Backend (FastAPI) — Azure App Service
| Module | Purpose |
|---|---|
| `routers/auth.py` | Student registration (OTP), login, admin login |
| `routers/menu.py` | Menu CRUD operations |
| `routers/slots.py` | Time slot management |
| `routers/orders.py` | Order creation, payment, cancellation |
| `routers/tokens.py` | Token generation and tracking |
| `routers/queue.py` | Queue management (mark served, arrived) |
| `routers/analytics.py` | ML-based forecasting, trends, analytics |
| `routers/websockets.py` | Real-time WebSocket for queue updates |
| `app/ml/` | Machine learning models for demand forecasting |
| `app/utils/scheduler.py` | Auto-creates daily time slots |
| `app/utils/security.py` | Password hashing, JWT token management |

### Admin Dashboard (React + Vite) — Firebase Hosting
| Component | Purpose |
|---|---|
| `LoginPage` | Admin authentication |
| `MenuManager` | Add/edit/delete menu items with meal types |
| `SlotManager` | Create and manage time slots |
| `PendingQueue` | Real-time queue view (WebSocket) |
| `WalkInOrder` | Walk-in order processing |
| `ServedHistory` | History of completed orders |
| `AnalyticsDashboard` | Charts, forecasting, demand analytics |
| `OrderRestrictionToggle` | Toggle order restrictions |

### Mobile App (Flutter) — Android APK
| Screen | Purpose |
|---|---|
| `login_screen` | Student login with email/password |
| `register_screen` | Student registration with OTP verification |
| `menu_screen` | Browse menu items by category and meal type |
| `cart_screen` | Cart with order summary and Razorpay payment |
| `token_screen` | View order token with QR code |
| `order_history_screen` | Past order history |

## Data Flow

```
Student Places Order:

  [Mobile App] ──POST /orders──► [FastAPI Backend] ──INSERT──► [PostgreSQL]
       │                                │
       │                                ├──► Generate Token
       │                                │
       ▼                                ▼
  [Razorpay SDK] ◄──────────── [Payment Verification]
       │
       ▼
  [Token Screen with QR Code]


Admin Manages Queue:

  [Admin Dashboard] ◄──WebSocket──► [FastAPI Backend] ──UPDATE──► [PostgreSQL]
       │                                   │
       ▼                                   ▼
  [Real-time Queue View]          [Status: PENDING → PAID → PREPARING → SERVED]
```

## CI/CD Pipeline

```
Developer Push ──► GitHub (production branch)
                        │
                        ▼
                  GitHub Actions
                   ├── Install Dependencies
                   ├── Run Tests (pytest)
                   └── Deploy to Azure App Service
```

## Technology Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter (Dart) |
| Admin Dashboard | React + TypeScript + Vite |
| Backend API | FastAPI (Python) |
| Database | PostgreSQL (Supabase) |
| Authentication | JWT + bcrypt + OTP (email) |
| Payments | Razorpay |
| Real-time | WebSocket |
| ML/Analytics | scikit-learn |
| Backend Hosting | Azure App Service (B1) |
| Admin Hosting | Firebase Hosting (GCP) |
| CI/CD | GitHub Actions |
| Version Control | Git + GitHub |
