# Deployment — Render + Cloudflare + Supabase + UptimeRobot

Free-tier production setup. Render's free web service sleeps after 15 min
without inbound traffic, so an UptimeRobot ping keeps it always-on.

## Architecture

```
Flutter app ──┐
              ├──► api.nkbuilds.live (Render) ──► Supabase Postgres
Admin (Firebase)─┘         │                        Supabase Storage
                           └── WebSocket /ws/queue (same service)
                                  ▲
UptimeRobot pings / every 5 min ──┘ (prevents free-tier sleep)
```

## One-time setup

### 1. Backend → Render

1. Sign up at https://render.com (free, no card needed).
2. **New → Blueprint** and connect the `smart-cafeteria-backend` repo —
   `render.yaml` creates the service automatically. (Or **New → Web
   Service**, runtime Python, same build/start commands as render.yaml.)
3. When prompted for env vars (`sync: false` entries), paste the values
   from your local `.env` — see `.env.example` for the full list:
   `DATABASE_URL`, `SECRET_KEY`, `MAIL_*`, `OPENWEATHER_API_KEY`,
   `ADMIN_EMAIL`, `ADMIN_PASSWORD`, `STAFF_EMAIL`, `STAFF_PASSWORD`,
   `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`.
   `ALLOWED_ORIGINS` is preset in render.yaml.
4. Deploy. You get `https://smart-cafeteria-api.onrender.com` —
   first visit cold-starts in ~1 min.

### 2. Custom domain → Cloudflare

1. Render dashboard → your service → **Settings → Custom Domains** →
   add `api.nkbuilds.live`. Render shows a CNAME target.
2. In **Cloudflare DNS** for `nkbuilds.live`, add:
   `CNAME api → <target>.onrender.com` — set to **DNS only** (grey cloud;
   Render handles TLS itself and WebSockets work either way, but DNS-only
   is simplest).
3. Render issues TLS automatically (~minutes). Verify:
   `https://api.nkbuilds.live/` → `{"status":"OK"}`.

### 3. Keep-alive → UptimeRobot (prevents sleep)

Render free spins down after 15 min without inbound traffic. An HTTP
monitor counts as traffic:

1. Sign up at https://uptimerobot.com (free).
2. **Add New Monitor → HTTP(s)**:
   - URL: `https://api.nkbuilds.live/`
   - Interval: **5 minutes** (free-tier minimum)
3. Done — the service never sleeps. Bonus: you get downtime email alerts,
   which replaces the monitoring you didn't have.

Note: an open WebSocket with no messages does NOT prevent sleep — only
inbound HTTP requests/messages do, which is why the ping matters.

### 4. Admin dashboard → redeploy

`.env.production` already points to `https://api.nkbuilds.live`:

```bash
cd smart-cafeteria-admin
npm run build
firebase deploy --only hosting
```

### 5. Flutter app

Defaults to `https://api.nkbuilds.live` at build time:

```bash
flutter build apk --release                                  # production
flutter run --dart-define=USE_LOCAL_BACKEND=true             # local backend
flutter run --dart-define=API_URL=http://<pc-ip>:8000         # custom backend
```

## Constraints

- **Single instance.** WebSocket manager + APScheduler are in-process —
  do not scale beyond 1 instance (free tier is 1 anyway). If you ever
  need scale-out, add Redis pub/sub first.
- **Cold starts.** If UptimeRobot ever fails, first request after sleep
  takes ~1 min. The ping prevents this in practice.
- **Rotate the leaked secrets** — old values lived in `config.py` git
  history: Supabase DB password, Gmail app password, OpenWeather key,
  `SECRET_KEY`.

## What changed in this migration

- `render.yaml` — Render Blueprint (build/start/health/env config)
- `Dockerfile` + `.dockerignore` — kept for portability (also works if
  you later move to Oracle Cloud or any Docker host)
- `app/config.py` — secrets removed from code; `.env.example` added
- `app/main.py` — lifespan handler, DB-checked health endpoint,
  tracebacks no longer leaked to clients
- Azure deploy workflows removed (subscription expired)
- Admin `.env.production` + Flutter `ApiService` → `api.nkbuilds.live`
