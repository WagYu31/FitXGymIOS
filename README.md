# FITX GYM — Full-Stack Mobile App (iOS SwiftUI + Go REST API + PostgreSQL & Redis)

End-to-end member application built for **FITX GYM (PT FitX Sehat Bersama)** (`#XTENDYOURLIMIT` — 24/7 Premium Gym Indonesia), aligning with FITX's full-stack architecture requirements: mobile client, authenticated REST API, relational PostgreSQL schema, Redis TTL security layer, payment gateway checkout, interactive club locator map, and automated tests.

## Architecture

```
FitXGymIOS/
├── FitXGym.xcodeproj/           # Native iOS 18+ / iOS 26 Liquid Glass SwiftUI App
├── FitXGym/
│   ├── FitXAPIClient.swift      # Async/await REST client (JWT Bearer + graceful offline fallback)
│   ├── SplashView.swift         # Official FITX logo & #ABF900 electric-lime splash animation
│   ├── LoginView.swift          # Email JWT login + WhatsApp/SMS OTP + Free Trial + Glass Loader
│   ├── HomeView.swift           # Pilates Reformer, Les Mills, Muay Thai, Yoga/TRX, Zumba + Bookings + Notifications
│   ├── SummaryView.swift        # #SUMMARY Activity Rings, Step Charts & interactive 7-day Workout Record
│   ├── ClubsView.swift          # Apple MapKit 10-club locator + Midtrans Membership Payment checkout
│   └── MainTabView.swift        # iOS 26 Liquid Glass nav + 60s Dynamic Anti-Replay QR Gate Pass
└── backend/
    ├── main.go                  # Go 1.22 net/http RESTful API + JWT Auth Middleware
    ├── auth.go                  # Salted HMAC password hashing, HS256 JWT, Signed QR, Midtrans SHA-512 webhook
    ├── redis.go                 # Zero-dependency Redis RESP2 TTL client (OTP & anti-replay QR) + memory fallback
    ├── store.go                 # Domain repository seeded with 10 FITX clubs & full class catalog
    ├── api_test.go              # Automated Go API tests (Auth, OTP, Booking, Anti-Replay QR, Payment Webhook)
    ├── migrations/001_init.sql  # Normalized PostgreSQL 16 schema with constraints, indexes & seed data
    └── docker-compose.yml       # PostgreSQL 16 + Redis 7 + Go API stack
```

## Key REST API Endpoints (`http://127.0.0.1:8080`)

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/health` | Service & Redis/cache health check |
| `POST` | `/api/v1/auth/login` | Email/password login -> issues signed HS256 JWT |
| `POST` | `/api/v1/auth/otp/request` | Generates 6-digit WhatsApp/SMS OTP stored in Redis (TTL 5m) |
| `POST` | `/api/v1/auth/otp/verify` | Verifies & consumes Redis OTP -> issues JWT |
| `GET` | `/api/v1/clubs` | Lists all 10 FITX branches with GPS coordinates & live crowd level |
| `GET` | `/api/v1/classes` | Authenticated class schedule (Pilatex, Les Mills, Muay Thai, Yoga/TRX, Zumba) |
| `POST` / `DELETE` | `/api/v1/bookings` / `/{classID}` | Atomic spot/credit booking (Pilatex credits, Reformer/Bike Spot Picker, Waitlist) & H-2h cancel policy |
| `POST` | `/api/v1/bookings/{classID}/promote` / `checkin` / `review` | Waitlist auto-promote, Coach studio verification & 1–5★ review logging to `#SUMMARY` |
| `POST` | `/api/v1/checkin/qr` & `/verify` | Single 60s HMAC Dynamic QR (Redis anti-replay): unlocks 24/7 Gate + **auto-checks in** confirmed studio classes |
| `POST` | `/api/v1/membership/freeze` & `/unfreeze` | Pauses membership (403 blocks Gate QR, Class & PT bookings) and restores access |
| `GET` / `POST` / `DELETE` | `/api/v1/pt/trainers` & `/pt/sessions` | Personal Trainer 1-on-1 booking, session sign-off (+450 kcal to `#SUMMARY`), and cancel refund |
| `GET` | `/api/v1/membership/plans` | FITX All-Club, Pilatex 10-Pack, and PT 5-Pack catalog |
| `POST` | `/api/v1/payments/checkout` | Creates Midtrans Snap sandbox order (`QRIS`, `BCA VA`, `GoPay`) |
| `POST` | `/api/v1/payments/webhook` | Verifies Midtrans SHA-512 signature, marks `PAID`, extends membership |
| `GET` | `/api/v1/notifications` | Member push notification feed |

## Quick Start

### 1. Run Backend & Tests (Go 1.22+)
```bash
cd backend
go test -v ./...                 # On macOS 26 + Go 1.22 add: -ldflags="-linkmode=external"
go run -ldflags="-linkmode=external" .
```

### 2. Or Run Full Stack with Docker (PostgreSQL 16 + Redis 7 + Go API)
```bash
cd backend
docker compose up --build
```

### 3. Run iOS App
Open `FitXGym.xcodeproj` in Xcode (16+ / 26+) and run on **iPhone 17 Pro Max Simulator**. The app automatically connects to `http://127.0.0.1:8080` (`GO API LIVE` indicator in Home & Clubs) and gracefully falls back to offline demo mode if the backend is stopped.
