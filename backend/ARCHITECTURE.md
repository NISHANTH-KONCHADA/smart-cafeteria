# System Architecture — Smart Cafeteria

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLOUD INFRASTRUCTURE                      │
│                                                                   │
│  ┌──────────────────────┐         ┌──────────────────────────┐   │
│  │   Render Web Service  │         │   Firebase Hosting       │   │
│  │   (free tier)         │         │   (Google Cloud)         │   │
│  │                       │         │                          │   │
│  │  ┌─────────────────┐  │         │  ┌────────────────────┐  │   │
│  │  │  FastAPI Backend │  │  HTTPS  │  │  React Admin       │  │   │
│  │  │  + Uvicorn       │◄─┼────────┼──┤  Dashboard         │  │   │
│  │  │  (1 worker)      │  │  REST   │  │  (Vite + TS)       │  │   │
│  │  └────────┬─────────┘  │         │  └────────────────────┘  │   │
│  │           │             │         │                          │   │
│  └───────────┼─────────────┘         └──────────────────────────┘   │
│              │                          ▲                           │
│              │ WebSocket (wss://)       │ api.nkbuilds.live          │
│              │ REST API (https://)      │ (Cloudflare DNS,           │
│              │                          │  DNS-only CNAME)          │
│  ┌───────────▼─────────────┐            └──────────────────────────┘   │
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

### Backend (FastAPI) — Render
| Module | Purpose |
|---|---|
| `routers/auth.py` | Student registration (OTP), login, QR login, admin login (env-var credentials) |
| `routers/menu.py` | Menu CRUD operations |
| `routers/slots.py` | Time slot management |
| `routers/orders.py` | Order creation, Razorpay order creation, signature-verified payment, cancellation, walk-in orders (admin-only) |
| `routers/tokens.py` | Token generation and tracking |
| `routers/queue.py` | Queue management (mark served, arrived) |
| `routers/analytics.py` | ML-based forecasting, trends, analytics |
| `routers/websockets.py` | Real-time WebSocket for queue updates |
| `app/ml/` | Machine learning models for demand forecasting |
| `app/utils/scheduler.py` | Auto-creates daily time slots |
| `app/utils/security.py` | Password hashing, JWT token management |
| `app/main.py` | App factory, CORS, lifespan startup + column migrations, health check |

### Admin Dashboard (React + Vite) — Firebase Hosting
| Component | Purpose |
|---|---|
| `Login` | Admin/staff authentication |
| `MenuManager` | Add/edit/delete menu items with meal types |
| `SlotManager` | Create and manage time slots |
| `PendingQueue` | Real-time queue view (WebSocket) |
| `StationQueue` | Per-category kitchen station queues |
| `KitchenView` / `KitchenSummary` | Kitchen prep overview |
| `WalkInOrder` | Walk-in POS (menu + cart split view) |
| `QRScanner` | Camera scan for student arrival check-in |
| `ServedHistory` | History of completed orders |
| `TokenDetailModal` | Order/token detail popup |
| `AnalyticsDashboard` | Charts, forecasting, accuracy report |
| `Sidebar` | Role-based navigation |

Design: light minimal theme — tokens in `admin/src/index.css`
(`--primary` maroon `#8B0037`, warm off-white surfaces).

### Mobile App (Flutter) — Android APK
| Screen | Purpose |
|---|---|
| `splash_screen` | Branded launch / auth-state routing |
| `login_screen` / `register_screen` / `reset_password_screen` | Auth flows (OTP via email) |
| `terms_screen` | Terms acceptance |
| `home_screen` | Dashboard — weather, next slot, quick actions |
| `menu_screen` | Browse menu by category and meal type |
| `slot_selection_screen` | Pick date/time slot with capacity |
| `cart_screen` | Cart + Razorpay checkout (signature-verified) |
| `token_screen` | Pickup token with QR code |
| `qr_scan_screen` | ID-card QR login |
| `history_screen` | Past orders |
| `profile_screen` / `edit_profile_screen` | Account management |
| `contact_screen` / `admin_queries_screen` | Support queries |

Design: light minimal theme — tokens in `lib/theme/app_theme.dart`
(`AppColors`, `AppSpacing`, `AppRadii`, `AppTextStyles`) and shared
widgets in `lib/widgets/app_widgets.dart` (`AppButton`, `AppCard`,
`AppTextField`, `AppEmptyState`).

## Data Flow

```
Student Places Order:

  [Mobile App] ──POST /orders──► [FastAPI Backend] ──INSERT──► [PostgreSQL]
       │                                │  (row-locked capacity + stock)
       │                                ├──► POST /orders/{id}/razorpay-order
       │                                │      └──► Razorpay Orders API
       ▼                                ▼
  [Razorpay Checkout] ──payment_id + order_id + signature──► [FastAPI]
       │                                                          │
       │                                            HMAC-SHA256 verify
       │                                                          ▼
       └─────────────────────────────── [Order → PAID + Token generated]


Admin Manages Queue:

  [Admin Dashboard] ◄──WebSocket──► [FastAPI Backend] ──UPDATE──► [PostgreSQL]
       │                                   │
       ▼                                   ▼
  [Real-time Queue View]          [Status: PENDING → PAID → PREPARING → SERVED]
```

## CI/CD & Deployment

```
Developer Push ──► GitHub (NISHANTH-KONCHADA/smart-cafeteria, main)
                        │
        ┌───────────────┼───────────────────┐
        ▼               ▼                   ▼
   Render auto-    Firebase Hosting     GitHub Actions
   deploy (API)    manual: npm run      (tests, when added)
                   build && firebase
                   deploy --only hosting
```

- Backend: push to `main` triggers a Render rebuild (root dir `backend/`).
- Admin: `cd admin && npm run build && firebase deploy --only hosting`.
- Mobile: `flutter build apk --release` → Firebase App Distribution.
- UptimeRobot pings `https://api.nkbuilds.live/` every 5 min (keep-alive + alerts).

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
| Backend Hosting | Render (free web service, single instance) |
| API Domain | `api.nkbuilds.live` — Cloudflare DNS-only CNAME |
| Admin Hosting | Firebase Hosting (`smart-cafeteria-admin`) |
| Uptime | UptimeRobot HTTP monitor (5-min keep-alive) |
| CI/CD | Render auto-deploy + Firebase CLI + GitHub Actions |
| Version Control | Git + GitHub |
