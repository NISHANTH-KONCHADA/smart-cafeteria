# Smart Cafeteria

Slot-based cafeteria pre-ordering system for Amrita University — students
order via a Flutter app, kitchen staff work a live queue on a React
dashboard, and a FastAPI backend handles everything in between.

## Layout

| Folder | Stack | Deploys to | Purpose |
|---|---|---|---|
| `backend/` | FastAPI + SQLAlchemy + WebSockets | Render (`api.nkbuilds.live`) | REST API, auth/OTP, payments, live queue, ML forecasting |
| `admin/` | React + TypeScript + Vite | Firebase Hosting | Kitchen/staff dashboard, menu & slot management, analytics |
| `mobile/` | Flutter | APK (sideload) | Student app — ordering, slots, tokens, payments |
| `docs/` | Static site + markdown | — | Project documentation, reports, diagrams |

## Quick start (local dev)

```bash
# 1. Backend — needs a .env (copy backend/.env.example and fill in values)
cd backend
python -m venv venv && source venv/bin/activate   # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000         # → http://localhost:8000

# 2. Admin dashboard
cd ../admin
npm install
npm run dev                                       # → http://localhost:5173

# 3. Mobile app
cd ../mobile
flutter pub get
flutter run --dart-define=USE_LOCAL_BACKEND=true  # talks to localhost backend
```

## Production URLs

- API: `https://api.nkbuilds.live` (Render free tier + UptimeRobot keep-alive)
- Admin: Firebase Hosting (`amrita-canteen-a441b.web.app`)
- DB/Storage: Supabase (ap-south-1)

Full deployment guide: `backend/DEPLOYMENT.md`

## Notes

- Backend runs a **single instance** — the WebSocket manager and
  scheduler are in-process. Don't scale past 1 replica without adding
  Redis pub/sub.
- Secrets live only in `.env` files (gitignored). Never commit them.
