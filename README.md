# Smart Cafeteria

Slot-based cafeteria pre-ordering system for Amrita University.

Students order food ahead of time through a Flutter app and pick it up
with a QR token; kitchen staff run a live queue on a React dashboard;
a FastAPI backend handles auth, orders, payments, and ML forecasting.

## Architecture

```
                        ┌─────────────────────────────┐
                        │        Cloudflare DNS        │
                        │   api.nkbuilds.live (CNAME)  │
                        └──────────────┬──────────────┘
                                       │
   ┌──────────────────┐     ┌──────────▼───────────┐     ┌──────────────────┐
   │  Flutter app      │     │  FastAPI backend      │     │  React admin      │
   │  (Web + Android)  │────►│  Render free tier     │◄────│  Firebase Hosting │
   │  smart-cafeteria- │     │  single uvicorn worker│     │  smart-cafeteria- │
   │  app.web.app      │     └──────────┬───────────┘     │  admin.web.app    │
   └──────────────────┘                 │                  └──────────────────┘
                          ┌─────────────┼────────────┐
                          ▼             ▼            ▼
                   ┌───────────┐ ┌──────────┐ ┌─────────────┐
                   │ Supabase  │ │ Gmail    │ │ Razorpay    │
                   │ Postgres  │ │ SMTP     │ │ (test mode) │
                   │ + Storage │ │ (OTP)    │ │             │
                   └───────────┘ └──────────┘ └─────────────┘
```

- **Backend** — `backend/` · FastAPI + SQLAlchemy (async) + WebSockets +
  APScheduler · deployed on Render, kept awake by an UptimeRobot ping
- **Admin dashboard** — `admin/` · React + TypeScript + Vite · Firebase
  Hosting · kitchen queue, walk-in POS, menu/slot management, monitor
  menu display, on-demand analytics
- **Student app** — `mobile/` · Flutter (Web + Android) · Firebase Hosting ·
  student ordering flow
- **Docs** — `docs/` · static documentation site + reports

## Repository layout

| Path | Contents |
|---|---|
| `backend/` | FastAPI API (`app/`), ML models (`app/ml/`), Alembic-free schema via `create_all` + idempotent column migrations, `render.yaml`, `DEPLOYMENT.md` |
| `admin/` | Vite React app — components in `src/components/`, theme tokens in `src/index.css` |
| `mobile/` | Flutter app — design tokens in `lib/theme/app_theme.dart`, shared widgets in `lib/widgets/app_widgets.dart`, screens in `lib/screens/` |
| `docs/` | User/developer documentation, diagrams, reports |

## Quick start (local dev)

```bash
# 1. Backend — copy backend/.env.example → backend/.env and fill in values
cd backend
python -m venv .venv && .venv\Scripts\activate        # Windows
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000            # → http://localhost:8000

# 2. Admin dashboard
cd ../admin
npm install
npm run dev                                          # → http://localhost:5173

# 3. Mobile app
cd ../mobile
flutter pub get
flutter run --dart-define=USE_LOCAL_BACKEND=true     # talks to localhost:8000
# or preview in browser: flutter run -d web-server --web-port=5000 --release
```

## Production

| Piece | URL / service |
|---|---|
| Student app (web) | `https://smart-cafeteria-app.web.app` (Firebase Hosting — Flutter web) |
| Admin dashboard | `https://smart-cafeteria-admin.web.app` (Firebase Hosting) |
| Menu monitor display | `https://smart-cafeteria-admin.web.app/?view=menu-display` (public 16:9 digital signage preview) |
| API | `https://api.nkbuilds.live` (Render → CNAME in Cloudflare, DNS-only) |
| Database + file storage | Supabase (`ap-south-1`) |
| Email (OTP) | Gmail SMTP |
| Payments | Razorpay (test mode) |
| Keep-alive + uptime | UptimeRobot → `https://api.nkbuilds.live/` every 5 min |

Full deployment guide: `backend/DEPLOYMENT.md`

## Design system

Both clients share one light, minimal palette — warm off-white
background, white surfaces, maroon primary `#8B0037`.

| Token | Value | Used for |
|---|---|---|
| `primary` | `#8B0037` | Buttons, active nav, accents, prices |
| `background` | `#FAF8F6` | App/page background |
| `surface` | `#FFFFFF` | Cards, inputs, panels |
| `surfaceAlt` | `#F3F0EC` | Secondary fills, hover states |
| `border` | `#E7E2DC` | Card/input borders |
| `text` / `textMuted` | `#1C1917` / `#78716C` | Primary / secondary text |
| `success` / `warning` / `error` | `#15803D` / `#B45309` / `#B91C1C` | Status semantics (+ `-soft` backgrounds) |

- **Flutter**: `mobile/lib/theme/app_theme.dart` (`AppColors`,
  `AppSpacing`, `AppRadii`, `AppTextStyles`) +
  `mobile/lib/widgets/app_widgets.dart` (`AppButton`, `AppCard`,
  `AppTextField`, `AppEmptyState`). All screens consume these — don't
  hardcode colors in new screens.
- **Admin**: CSS custom properties in `admin/src/index.css`
  (`--primary`, `--surface`, `--surface-border`, `--text-muted`, …).
  Prefer `var(--token)` over raw hex/rgba in component styles.

## API security model

- Students: JWT (`student_id` claim) — orders/pay/cancel are scoped to
  the token owner
- Admin/staff: separate JWT (`role` claim) — required for menu, slots,
  walk-in orders, analytics
- Payments: Razorpay order created server-side; checkout returns
  `payment_id` + `order_id` + `signature`, verified via HMAC-SHA256
  before an order is marked PAID
- Concurrency: `SELECT … FOR UPDATE` row locks on student/slot/menu-item
  rows prevent capacity oversell and stock races
- Secrets only in `.env` (gitignored) — see `backend/.env.example`

## Notes

- Backend runs a **single instance** — the WebSocket manager and
  scheduler hold in-process state. Don't scale past 1 replica without
  adding Redis pub/sub.
- Admin/staff dashboard credentials come from `ADMIN_*`/`STAFF_*` env
  vars; Razorpay keys from `RAZORPAY_*` — all listed in
  `backend/.env.example` and `backend/render.yaml`.
- Schema changes: `create_all` handles new tables; new columns on
  existing tables need an idempotent `ALTER TABLE … IF NOT EXISTS` in
  the lifespan startup (see `app/main.py`) until Alembic is adopted.
