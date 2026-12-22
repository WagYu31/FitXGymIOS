# FITX GYM — Full-Stack 24/7 Fitness Ecosystem (iOS SwiftUI + Go REST API + Web Admin Command Center)

![Platform](https://img.shields.io/badge/iOS-SwiftUI%2018%2B%20%2F%2026-000000?logo=apple&logoColor=white)
![Backend](https://img.shields.io/badge/Backend-Go%201.22%20REST%20API-00ADD8?logo=go&logoColor=white)
![Web Admin](https://img.shields.io/badge/Web%20Portal-Operations%20%26%20BI-ABF900?labelColor=0D1117)
![Database](https://img.shields.io/badge/DB-PostgreSQL%2016%20%2B%20Redis%207-336791?logo=postgresql&logoColor=white)
![Tests](https://img.shields.io/badge/Go%20Tests-8%2F8%20Passing-22C55E)

End-to-end digital fitness platform built for **FITX GYM (PT FitX Sehat Bersama)** (`#XTENDYOURLIMIT` — 24/7 Premium Gym Network across 10 branches in Indonesia). The repository combines a **single-binary role-based iOS SwiftUI app** (Member App + Coach/PT Mode), a **zero-dependency Go 1.22 REST API** with server-side JWT RBAC & Redis anti-replay security, and a **real-time Web Admin Operations & BI Command Center**.

---

## UI Showcase

### iOS App — Native SwiftUI (iPhone 17 Pro Max • Liquid Glass)

<table>
  <tr>
    <td align="center" width="20%">
      <img src="docs/screenshots/ios_00_login.jpg" alt="FITX iOS Login & OTP" width="190" /><br/>
      <sub><b>Login, OTP &amp; Free Trial</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/ios_01_summary.jpg" alt="FITX iOS Summary Rings & InBody" width="190" /><br/>
      <sub><b>#SUMMARY Rings &amp; InBody</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/ios_03_profile.jpg" alt="FITX iOS Profile & 24/7 Safety" width="190" /><br/>
      <sub><b>Profile, Safety &amp; Referral</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/ios_02_wearables.jpg" alt="FITX iOS Apple Watch & Garmin Sync" width="190" /><br/>
      <sub><b>Apple Watch &amp; Garmin Sync</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/ios_04_edit_profile.png" alt="FITX iOS Edit Profile & PAR-Q" width="190" /><br/>
      <sub><b>Edit Identity &amp; PAR-Q</b></sub>
    </td>
  </tr>
</table>

### Web Admin Portal — 24/7 Operations &amp; BI Command Center (`/admin/`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_01_login.png" alt="FITX Web Operations Portal Login" /><br/>
      <sub><b>Operations Portal Auth Gate (HQ Super Admin &amp; Club Staff)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_02_overview.png" alt="FITX Web Overview & Live 24/7 Gate" /><br/>
      <sub><b>Overview, Live 24/7 Turnstile Telemetry &amp; Revenue Mix</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_03_analytics_bi.png" alt="FITX Web Analytics & Business Intelligence" /><br/>
      <sub><b>Analytics &amp; BI (Footfall, 7x24 Heatmap, Stacked Revenue &amp; Funnel)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_05_service_desk.png" alt="FITX Web Service Desk & 24/7 Member Care" /><br/>
      <sub><b>Service Desk Concierge (Split-Pane Inbox, Kanban &amp; Safety Desk)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_04_members_crm.png" alt="FITX Web Members CRM" /><br/>
      <sub><b>Members CRM (Cohorts, Member 360°, PAR-Q &amp; Freeze Control)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_06_classes_ops.png" alt="FITX Web Classes & Studio Ops" /><br/>
      <sub><b>Classes &amp; Studio Ops (Pilatex Spot Map, Enroll &amp; Roster Check-In)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_07_coaches_pt.png" alt="FITX Web Coaches & Personal Trainers" /><br/>
      <sub><b>Coaches &amp; PT Management (Weekly Load, Slots &amp; iOS Coach Mode)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_08_clubs_crowd.png" alt="FITX Web 10-Club Crowd Control" /><br/>
      <sub><b>10-Club 24/7 Network &amp; Live Crowd Presets</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_09_finance_plans.png" alt="FITX Web Finance, Midtrans, Plans & Promos" /><br/>
      <sub><b>Finance, Midtrans &amp; POS Ledger, Plans Catalog &amp; Promo Engine</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web_10_broadcast_push.png" alt="FITX Web Broadcast Push & Lifecycle Automations" /><br/>
      <sub><b>Broadcast Campaign Studio, iOS Preview &amp; Lifecycle Automations</b></sub>
    </td>
  </tr>
</table>

---

## System Architecture

```mermaid
flowchart LR
    subgraph Mobile["iOS App (Single SwiftUI Binary)"]
        M["Member Mode<br/>Home • Summary • Clubs • 24/7 QR • Profile"]
        C["Coach / PT Mode<br/>Studio Roster • PT Sign-Off • InBody Log"]
    end

    subgraph Web["Web Admin Portal (/admin/)"]
        A["HQ Super Admin & Club Staff<br/>BI Analytics • CRM • Service Desk • Finance • Broadcast"]
    end

    subgraph API["Go 1.22 REST API (:8080)"]
        GW["net/http Router + HS256 JWT + Server-Side RBAC"]
        ST["Domain Store & Business Rules<br/>Credits • Waitlist • Strikes • Freeze • Midtrans"]
    end

    subgraph Infra["Infrastructure"]
        PG[("PostgreSQL 16<br/>migrations/001_init.sql")]
        RD[("Redis 7 TTL<br/>60s Anti-Replay QR & OTP")]
    end

    M -->|Bearer JWT| GW
    C -->|Bearer JWT| GW
    A -->|Bearer JWT| GW
    GW --> ST
    ST --> PG
    GW --> RD
```

---

## Repository Structure

```text
FitXGymIOS/
├── FitXGym.xcodeproj/              # Xcode project (PBXFileSystemSynchronizedRootGroup)
├── Info.plist                      # iOS HealthKit, Motion, Location, & Photo permissions
├── FitXGym/                        # Native SwiftUI iOS App (iOS 18+ / iOS 26 Liquid Glass)
│   ├── FitXGymApp.swift            # Root app state, role router (MEMBER vs COACH), & kinetic launch portal
│   ├── SplashView.swift            # 3-piece vector kinetic FITX logo assembly & #ABF900 laser trace
│   ├── LoginView.swift             # Email JWT login, WhatsApp/SMS OTP, Free Trial lead CTA, & portal transition
│   ├── MainTabView.swift           # Member Liquid Glass floating tab bar + 60s Dynamic Anti-Replay QR modal
│   ├── HomeView.swift              # Studio booking (Pilatex/Les Mills/Muay Thai/HYROX/Yoga/Zumba), spots & inbox
│   ├── SummaryView.swift           # #SUMMARY Activity Rings, HealthKit/Apple Watch/Garmin sync, InBody & goals
│   ├── ClubsView.swift             # Apple MapKit 10-club locator, live crowd badges, & Midtrans checkout
│   ├── ProfileView.swift           # Avatar PhotosPicker, 24/7 Emergency Contact, PAR-Q Waiver, Referral, 5.1.1(v) delete
│   ├── CoachMainView.swift         # Dedicated iOS Coach Mode: Roster Check-In/Promote, PT Sign-Off, InBody, Staff QR
│   ├── WorkoutExperienceViews.swift# Studio class detail, Reformer/Bike Spot Picker, PT booking, & review modals
│   ├── FitXAPIClient.swift         # Async/await REST client (JWT Bearer + graceful offline fallback)
│   ├── HealthAndMotionManager.swift# CoreMotion / HealthKit telemetry bridge
│   ├── Models.swift                # Shared Codable domain models
│   ├── Theme.swift                 # FITX design system (#0B0D10 obsidian & #ABF900 electric lime)
│   └── Assets.xcassets/            # Official FITX logos, app icon, & studio photography
├── go.mod                          # Root Go 1.22 module shared by local CLI, Docker, & Vercel Serverless
├── vercel.json                     # Vercel config: static Web Admin (web/) + Go Serverless (/api/* & /health)
├── api/
│   └── index.go                    # Vercel Go Serverless Function entrypoint (package handler)
├── pkg/fitxapi/                    # Core Go 1.22 REST API library (zero third-party runtime dependencies)
│   ├── server.go                   # HTTP router, JWT/RBAC middleware, & local /admin/ portal server
│   ├── auth.go                     # Salted HMAC password hashing, HS256 JWT, Signed QR, Midtrans SHA-512 webhook
│   ├── store.go                    # Thread-safe domain state, seeded 10 clubs/coaches/members/tickets/promos
│   ├── redis.go                    # Pure-Go Redis RESP2 TTL client (OTP & anti-replay QR) + in-memory fallback
│   └── api_test.go                 # 8 automated integration test suites covering auth, booking, QR, payments & RBAC
├── backend/                        # Local & Docker server runner + SQL migrations
│   ├── main.go                     # Local HTTP server binary entrypoint (:8080)
│   ├── migrations/001_init.sql     # Normalized PostgreSQL 16 schema with constraints, indexes & seed data
│   ├── Dockerfile                  # Multi-stage Alpine container build
│   └── docker-compose.yml          # PostgreSQL 16 + Redis 7 + Go API stack
└── web/                            # FITX 24/7 Operations & BI Command Center (Vanilla HTML/CSS/ES Modules)
    ├── index.html                  # 9 operational modules + 12 native <dialog> workflows
    ├── styles.css                  # Obsidian + Electric Lime (#ABF900) responsive enterprise design system
    ├── app.js                      # Live API sync, SVG BI charts, Split-Pane/Kanban Service Desk, & CSV exports
    └── assets/                     # Synced FITX brand & studio imagery
└── docs/
    └── screenshots/                # iOS mobile & Web Admin UI showcase captures
```

---

## Role-Based Access Control (4 Roles) & Demo Accounts

Every endpoint enforces **server-side JWT RBAC**. Members and Coaches share the same iOS app binary (complying with App Store Guideline 4.2/3.1), while Back-Office roles manage all 10 clubs through the Web Admin Portal.

| Role | Platform | Scope | Demo Email | Password |
|---|---|---|---|---|
| `MEMBER` | iOS App (`MainTabView`) | Personal bookings, 24/7 QR, InBody, Midtrans, Profile | `xsquad@fitxgym.id` | `fitx247password` |
| `COACH` | iOS App (`CoachMainView`) | Assigned studio roster check-in/promote, PT sign-off, member InBody | `coach.raka@fitxgym.id` | `coach247` |
| `CLUB_STAFF` | Web Admin (`/admin/`) | Single assigned branch (`FITX Bintaro`) operations & Service Desk | `staff.bintaro@fitxgym.id` | `staff247` |
| `SUPER_ADMIN` | Web Admin (`/admin/`) | All 10 clubs HQ, BI Analytics, pricing, credits, refunds, promos | `admin@fitxgym.id` | `admin247` |

Additional seeded accounts:
- **Coaches (`coach247`):** `coach.clara@fitxgym.id`, `coach.bima@fitxgym.id`, `coach.nadia@fitxgym.id`
- **Members (`fitx247password`):** `nadia.member@fitxgym.id`, `dimas.frozen@fitxgym.id` *(Frozen)*, `alya.putri@fitxgym.id`, `reza.m@fitxgym.id` *(Pending VA + missing PAR-Q + 2/3 strikes)*, `fajar.n@fitxgym.id`, `clara.w@fitxgym.id`, `kevin.t@fitxgym.id`

---

## Feature Highlights

### 1. iOS Member App (`FitXGym/`)
- **Kinetic Launch & Login Portal:** 3-piece vector FITX logo assembly, laser trace animation, Email/Password JWT login, WhatsApp/SMS 6-digit OTP verification, and Free Trial lead CTA.
- **Single 60s Dynamic Anti-Replay QR Gate Pass:** HMAC-signed QR token cached in Redis with 60-second TTL; blocks screenshot replay (`409 Conflict`) and **auto-checks in** confirmed studio classes upon turnstile tap.
- **Studio Booking & Pilatex Bed Picker:** Book Pilates Reformer, Les Mills BODYPUMP, Muay Thai & Boxing, HYROX & Cycling, Yoga & TRX, and Zumba. Includes atomic spot/bed selection, Pilatex credit accounting, automatic waitlist promotion, and H-2h late-cancel strike enforcement.
- **`#SUMMARY` & Wearables:** Activity Rings (Move / Exercise / Stand), Apple Watch / HealthKit / Garmin sync, 7-day workout bar chart, custom daily goals, and InBody composition history.
- **10-Club MapKit Locator & Midtrans Checkout:** Interactive Apple Map across 10 FITX branches with live crowd badges (`Quiet` / `Moderate` / `Active`), plus All-Club, Pilatex 10-Pack, and PT 5-Pack checkout (`QRIS`, `BCA VA`, `GoPay`).
- **Profile & 24/7 Safety Compliance:** `PhotosPicker` avatar upload (persisted locally + synced via API), 24/7 Emergency Contact for unstaffed hours, PAR-Q Health Waiver toggle, Referral Code copy/share, Membership Freeze/Unfreeze, and App Store Guideline 5.1.1(v) account deletion flow.

### 2. iOS Coach / Personal Trainer Mode (`CoachMainView.swift`)
- Automatic JWT role routing upon sign-in (zero separate app install needed).
- **Classes & Roster:** Verify member studio attendance (`Check-In`) and promote waitlisted participants (`Promote`).
- **PT 1-on-1 Clients:** Sign off completed sessions (auto-logs `+450 kcal` to member `#SUMMARY`) and record InBody scan measurements directly onto a client's profile.
- **Coach Profile & Staff 24/7 QR:** Staff turnstile pass and live performance stats.

### 3. Web Admin Operations & BI Command Center (`http://127.0.0.1:8080/admin/`)
- **Overview & Live 24/7 Gate:** Real-time KPI sparklines, 24-hour footfall curve, revenue donut chart, live turnstile log, manual front-desk gate unlock, and quick branch crowd switches.
- **Analytics & Business Intelligence:** 3 smart-grouped analytical pillars with interactive floating tooltips:
  1. *24/7 Demand & Capacity* — Dual-layer hourly footfall SVG + 7-Day × 24h Utilization Heatmap.
  2. *Revenue & Retention* — Multi-series stacked revenue chart + Member Lifecycle Conversion Funnel.
  3. *Studio & Network Benchmark* — Discipline occupancy ranking + 10-Club performance matrix.
- **Members CRM:** 4 KPI cards, quick cohort filters (*VIP*, *Safety Incomplete*, *Frozen Win-Back*, *Has Strikes*), front-desk registration, live profile & PAR-Q editing, **Member 360° Inspector**, Freeze/Unfreeze, Credit Adjustment (HQ), Strike Reset, and CSV export.
- **Service Desk & 24/7 Member Care Concierge:** Split-Pane Inbox + 3-column **Kanban Board** (`OPEN` | `IN_PROGRESS` | `RESOLVED`), SLA KPIs, PIC/Priority assignment, persistent Member Reply & Internal Staff Notes timeline (replies push live to iOS notifications), quick-reply macros, 1-click Free Trial Lead → Active Member conversion, **24/7 Safety Compliance Desk**, and Front-Desk Quick Concierge shortcuts.
- **Classes & Studio Ops:** KPI strip, **Studio Cards / Schedule Table** toggle, inline visual Pilatex Reformer / HYROX Bike spot map, front-desk `+ Enroll Member`, class CRUD, and roster Check-In / Waitlist Promote.
- **Coaches & Personal Trainers:** KPI strip, weekly load & payout estimates, 1-click `+ Book PT`, Copy iOS Login, Coach CRUD synced live to iOS Coach Mode, and full PT Assignment Schedule table.
- **Clubs & Crowd Control:** 10-club floor load telemetry (`90+ machines`), bulk crowd presets (*Late Night Quiet*, *Balanced*, *Peak Rush Hour*), and per-branch live crowd switches synced to iOS.
- **Finance, Midtrans, Plans & Promos:** Revenue KPIs, payment channel mix bar, Midtrans & Front-Desk POS ledger (`+ Record POS Payment`, `Settle PAID`, `Refund`, CSV export), PT 1-on-1 Sign-Off & Booking, live Membership Plan pricing editor, and **Promo & Voucher Codes Engine**.
- **Broadcast Push & Lifecycle Automations:** Live audience reach counter, 6 campaign templates, iOS deep-link selector, interactive **Lock-Screen / In-App Inbox** iPhone preview, toggleable **Automated Lifecycle Push Triggers**, and Delivery Audit Log + CSV export.

---

## REST API Reference (`http://127.0.0.1:8080`)

### Auth & Public Endpoints
| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/health` | Health check + active cache backend (`redis` or `in-memory-ttl`) |
| `POST` | `/api/v1/auth/login` | Email/password login → signed HS256 JWT + user profile |
| `POST` | `/api/v1/auth/otp/request` | Issues 6-digit WhatsApp/SMS OTP (TTL 5m) |
| `POST` | `/api/v1/auth/otp/verify` | Verifies & consumes OTP → issues JWT |
| `GET` | `/api/v1/clubs` | Lists all 10 FITX branches with GPS & live crowd status |
| `GET` | `/api/v1/membership/plans` | Lists commercial membership & credit packages |
| `POST` | `/api/v1/payments/webhook` | Midtrans SHA-512 signature verification & automatic activation |

### Member Endpoints (Authenticated `Bearer JWT`)
| Method | Endpoint | Description |
|---|---|---|
| `GET` / `PUT` / `DELETE` | `/api/v1/profile` | Fetch profile, update identity/avatar/emergency/PAR-Q, or request deletion |
| `GET` | `/api/v1/classes` | Class schedule + active booking & taken Reformer/Bike spots |
| `POST` / `DELETE` | `/api/v1/bookings` / `/{classID}` | Atomic booking (credits, spot lock, waitlist) & H-2h cancel policy |
| `POST` | `/api/v1/bookings/{classID}/promote` \| `checkin` \| `review` | Waitlist promote, studio verification, & 1–5★ review |
| `POST` | `/api/v1/checkin/qr` & `/api/v1/checkin/verify` | Generate & verify 60s anti-replay QR (+ auto studio check-in) |
| `POST` | `/api/v1/membership/freeze` & `/unfreeze` | Freeze/unfreeze membership (blocks gate/booking with `403` while frozen) |
| `GET` / `POST` / `DELETE` | `/api/v1/pt/trainers`, `/api/v1/pt/sessions`, `/complete` | Personal Trainer catalog, 1-on-1 booking, sign-off, & cancel |
| `POST` / `GET` | `/api/v1/payments/checkout` & `/api/v1/payments` | Create Midtrans Snap order & view member transaction history |
| `GET` / `POST` / `PUT` | `/api/v1/summary`, `/inbody`, `/goals`, `/workouts/complete` | `#SUMMARY` telemetry, InBody scans, goals, & workout logging |
| `GET` | `/api/v1/notifications` | Member iOS notification inbox (bookings, care replies, broadcasts) |

### Coach & Admin RBAC Endpoints
| Method | Endpoint | Allowed Roles | Description |
|---|---|---|---|
| `GET` | `/api/v1/coach/dashboard` | `COACH`, `CLUB_STAFF`, `SUPER_ADMIN` | Coach classes, rosters, PT sessions, & stats |
| `POST` | `/api/v1/coach/classes/{classID}/roster/{memberID}/checkin` \| `promote` | `COACH`, `CLUB_STAFF`, `SUPER_ADMIN` | Studio attendance check-in & waitlist promotion |
| `POST` | `/api/v1/coach/pt/{sessionID}/complete` | `COACH`, `CLUB_STAFF`, `SUPER_ADMIN` | Sign off 1-on-1 PT session (`+450 kcal` to member) |
| `POST` | `/api/v1/coach/members/{memberID}/inbody` | `COACH`, `CLUB_STAFF`, `SUPER_ADMIN` | Log client InBody composition scan |
| `GET` | `/api/v1/admin/overview` | `CLUB_STAFF`, `SUPER_ADMIN` | Full back-office dataset (KPIs, CRM, tickets, finance, promos, automations) |
| `POST` / `PUT` | `/api/v1/admin/members`, `/{memberID}`, `/freeze`, `/unfreeze`, `/reset-strikes` | `CLUB_STAFF`, `SUPER_ADMIN` | Front-desk member onboarding, edit, freeze control, & strike reset |
| `POST` | `/api/v1/admin/members/{memberID}/credits` | `SUPER_ADMIN` | Adjust member Pilatex & PT credit balances |
| `POST` | `/api/v1/admin/checkins/manual` | `CLUB_STAFF`, `SUPER_ADMIN` | Front-desk manual 24/7 turnstile unlock & auto studio check-in |
| `POST` / `PUT` / `DELETE` | `/api/v1/admin/classes`, `/{classID}`, `/{classID}/enroll` | `CLUB_STAFF`, `SUPER_ADMIN` | Manage studio schedule & front-desk member enrollment |
| `POST` / `PUT` | `/api/v1/admin/coaches`, `/{trainerID}` & `/api/v1/admin/pt/book` | `CLUB_STAFF`, `SUPER_ADMIN` | Manage coaches (syncs iOS Coach accounts) & front-desk PT booking |
| `PUT` / `POST` | `/api/v1/admin/clubs/{clubID}/crowd` & `/clubs/crowd/bulk` | `CLUB_STAFF` *(scoped)*, `SUPER_ADMIN` | Live branch crowd control & bulk presets |
| `POST` / `PUT` | `/api/v1/admin/payments/manual`, `/{orderID}/settle`, `/refund`, `/plans/{id}`, `/promos` | `CLUB_STAFF` *(POS)*, `SUPER_ADMIN` | POS entry, VA settlement, refunds, plan pricing, & voucher codes |
| `POST` / `PUT` | `/api/v1/admin/tickets`, `/{ticketID}`, `/{ticketID}/messages` | `CLUB_STAFF`, `SUPER_ADMIN` | Service Desk lifecycle, PIC/priority, & persistent iOS member replies |
| `POST` / `PUT` | `/api/v1/admin/broadcast` & `/automations/{ruleID}/toggle` | `CLUB_STAFF`, `SUPER_ADMIN` | Segmented push campaigns & automated lifecycle triggers |

---

## Quick Start

### 1. Run Go API + Web Admin Portal Locally (Go 1.22+)

```bash
go test -v ./...
go run ./backend
```

> **macOS 26 (arm64) + Go 1.22 note:** Pass `-ldflags="-linkmode=external"` when building/testing, and ad-hoc sign compiled binaries (`codesign --force --sign - <binary>`):
> ```bash
> go test -v -ldflags="-linkmode=external" ./...
> go build -ldflags="-linkmode=external" -o /tmp/fitxgym-api ./backend && codesign --force --sign - /tmp/fitxgym-api
> /tmp/fitxgym-api
> ```

Once running:
- **Web Admin Portal:** `http://127.0.0.1:8080/admin/`
- **API Health Check:** `http://127.0.0.1:8080/health`

### 2. Deploy Web Admin + Go API to Vercel (1-Click)

1. Open **[vercel.com/new](https://vercel.com/new)** and import **`WagYu31/FitXGymIOS`**.
2. Keep Framework Preset as **Other** (configured automatically by `vercel.json`).
3. *(Optional)* Set `JWT_SECRET` and `PAYMENT_WEBHOOK_SECRET` in Vercel Environment Variables.
4. Click **Deploy** — Vercel serves the Web Admin Command Center from `web/` at `/` & `/admin/` and runs the Go 1.22 API at `/api/v1/*` and `/health` via `api/index.go`.

> *Note:* Without an external PostgreSQL/Redis connection, the serverless in-memory store resets on cold starts (ideal for live preview/demo; wire `backend/migrations/001_init.sql` for persistent production storage).

### 3. Run Full Stack with Docker (PostgreSQL 16 + Redis 7 + Go API)

```bash
cd backend
docker compose up --build
```

Environment variables supported by the Go server:
- `PORT` (default `8080`)
- `JWT_SECRET` (default `fitx-gym-dev-jwt-secret`)
- `PAYMENT_WEBHOOK_SECRET` (default `fitx-midtrans-dev-secret`)
- `REDIS_ADDR` (default `127.0.0.1:6379`; falls back gracefully to in-memory TTL cache if Redis is unavailable)
- `WEB_DIR` (optional path override for `web/` static files)

### 4. Run the iOS App

1. Open `FitXGym.xcodeproj` in **Xcode 16+ / 26+**.
2. Select **iPhone 17 Pro Max Simulator** (or physical device) and press `⌘R`.
3. The app connects automatically to `http://127.0.0.1:8080` (`GO API LIVE` indicator) and gracefully falls back to offline demo mode if the backend is offline.
4. Sign in as `xsquad@fitxgym.id` for **Member Mode** or `coach.raka@fitxgym.id` for **Coach Mode**.

---

## Automated Tests

All 8 Go integration test suites in `backend/api_test.go` verify end-to-end API behavior:
1. `TestAuthGuardAndOTPLogin` — 401 guard, OTP issuance/verification, JWT login
2. `TestClassBookingAndCancellation` — Reformer spot lock (`409`), credit deduction/refund, waitlist promotion, studio check-in, & coach review
3. `TestDynamicQRCheckInAntiReplay` — 60s QR verification, auto class check-in, & replay rejection (`409`)
4. `TestMembershipFreezeAndPTSessionLifecycle` — Freeze blocking (`403`), unfreeze, PT booking & completion
5. `TestPaymentCheckoutAndWebhookSignature` — Midtrans order creation, tampered webhook rejection (`403`), & valid SHA-512 settlement
6. `TestCompleteWorkoutUpdatesSummary` — `#SUMMARY` kcal/minutes increment, InBody logging, & custom goals
7. `TestProfileGetUpdateAndDelete` — Profile fetch/update/avatar persistence, validation (`400`), & account deletion request
8. `TestRBACCoachAndAdminFlows` — Server-side 4-role RBAC enforcement, branch scoping (`403`), Coach mode ops, CRM, Service Desk replies, POS payments, promos, bulk crowd, & static `/admin/` serving

---

## License

Built for **FITX GYM (PT FitX Sehat Bersama)** showcase & full-stack engineering demonstration.
