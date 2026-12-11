# PG App — Paying Guest Accommodation & Property Management Platform

Developed for **Plant Green Inertia Private Limited (PGI)**.

**Tagline:** *Find your perfect place to stay*

PG App is a full-stack Paying Guest (PG) discovery and property management platform tailored for Tamil Nadu, built with **Flutter** (Android & iOS), **Node.js + Express**, and **MongoDB / MongoDB Atlas**.

---

## Application Features

- **Role-Based Email Authentication & Account Security**:
  - Separate **User** and **PG Owner** registration, sign-in, session persistence (`JWT` + `tokenVersion` revocation), profile editing, and full cascading account deletion.
  - **Forgot Password & Legacy Account Recovery**: 6-digit HMAC-SHA256 email OTP verification flow (with rate limiting, attempt lockout, and legacy passwordless account password setup).
  - **Youth Privacy Safeguards**: Minimum registration age check (`>= 13`) and locked enquiry phone privacy (`showContactOnEnquiry = false`) for users under 18.
  - **Google Sign-In Intentionally Removed**: Authentication uses standard email/password and secure SMTP OTP recovery while preserving Firebase Cloud Messaging (`FCM`) support.
- **Tamil Nadu-Wide & Geospatial PG Discovery**:
  - Coverage across all **38 Tamil Nadu districts** with locality, city, PIN code, and GPS detection (`1 km – 100 km` radius filtering) plus interactive OpenStreetMap map previews (`OsmMapPreview`).
  - Live **OpenStreetMap & Overpass / Nominatim** external PG discovery with automatic deduplication against owner-listed PGs and zero paid Maps/Places keys required.
  - Multi-filter search (district, locality, rent range, gender category, AC/Non-AC, food inclusion, sharing types, amenities, sort order).
- **Smart PG Match, Comparison & Budget Planning**:
  - Weighted rule-based **Smart PG Match** (`0–100` score across Budget 30, Location 25, Room Type 15, Food 10, Sharing 10, Amenities 10).
  - Side-by-side **Compare PGs** (`2–6` listings) and interactive **Monthly Budget Calculator** (rent, food, AC, commute, security deposit).
  - User **Favourites** and **Privacy-Safe Owner Analytics** (owners see only aggregate favourite counts — never resident PII).
- **PG Owner Property & Media Management**:
  - Create, edit, pause/publish, and delete PG listings with room capacity tracking, house rules, and multi-image uploads (EXIF stripped, Cloudinary support in production, local disk fallback in dev, and owner-isolated image deletion).
- **Notifications, Daily Quote & UX**:
  - Deterministic **55-quote pool** with an offline-capable **Android Home Screen Quote Widget** (`QuoteWidgetProvider`), scheduled 8:00 AM local notifications, optional FCM new-PG push alerts, Light/Dark themes, and English / Tamil UI support.

---

## Technology Stack

| Layer | Technologies |
|---|---|
| **Mobile App** | Flutter (3.50.x), Dart (3.14.x), Provider, `http`, `flutter_secure_storage`, `shared_preferences`, `geolocator`, `geocoding`, `cached_network_image`, `home_widget`, `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `image_picker`, `share_plus`, `url_launcher`, `google_fonts` |
| **Backend API** | Node.js (>= 22 LTS), Express 5, Mongoose 9, JWT (`jsonwebtoken`), `bcryptjs`, `express-validator`, `helmet`, `express-rate-limit`, `multer`, `cloudinary`, `nodemailer`, `firebase-admin` |
| **Database** | MongoDB (Local Community Server or MongoDB Atlas M0+ with `2dsphere` geospatial indexes) |
| **Discovery & Maps** | OpenStreetMap Tiles, Overpass API, Nominatim, Offline 38-District Tamil Nadu Dataset |
| **Testing** | Jest + Supertest + `mongodb-memory-server` (Backend), `flutter analyze` + `flutter_test` (Frontend) |

---

## Project Folder Structure

```text
PG_App/
├── mobile_app/                     # Flutter Android & iOS client
│   ├── android/                    # Gradle Kotlin DSL, AndroidManifest, network security config, QuoteWidgetProvider
│   ├── ios/                        # iOS Runner project & Info.plist
│   ├── assets/                     # Bundled offline fallback room images
│   ├── lib/
│   │   ├── config/                 # Runtime API URL & platform detection (`AppConfig`)
│   │   ├── constants/              # Colors, localization strings, quotes, Tamil Nadu dataset
│   │   ├── models/                 # `AppUser`, `PgListing`, `SmartMatchResult`, `AppNotificationModel`
│   │   ├── providers/              # `AuthProvider`, `PgProvider`, `OwnerProvider`, `ThemeProvider`
│   │   ├── routes/                 # Named route navigation (`AppRouter`)
│   │   ├── screens/                # Auth, User, Owner, and shared PG detail/notification screens
│   │   ├── services/               # `ApiClient`, auth/pg/location/notification/widget services
│   │   ├── themes/                 # Material 3 light & dark themes
│   │   └── widgets/                # Property cards, shimmers, Smart Match gauge, OSM preview, dialogs
│   ├── test/widget_test.dart       # Flutter unit & widget regression suite
│   ├── pubspec.yaml & pubspec.lock
├── backend/                        # Node.js + Express + Mongoose REST API
│   ├── src/
│   │   ├── config/                 # `env.js`, `db.js`, `cloudinary.js`, `firebase.js`
│   │   ├── controllers/            # Auth, PG, Profile, Favourite, Other/SmartMatch controllers
│   │   ├── data/                   # Tamil Nadu 38-district reference data
│   │   ├── middleware/             # JWT auth (`tokenVersion` check), upload & magic-byte validation
│   │   ├── models/                 # `User`, `PgListing`, `Favourite`, `Notification`, `DeviceToken`, `PgReport`
│   │   ├── routes/                 # REST route definitions
│   │   ├── services/               # Overpass/Nominatim, Smart Match scoring, SMTP email, notifications
│   │   ├── utils/                  # Quotes, error classes, request sanitization
│   │   ├── validators/             # Express-validator chains
│   │   ├── app.js & server.js      # Express app factory & HTTP server (`0.0.0.0:PORT`)
│   ├── scripts/seed.js             # Local development database seeder
│   ├── tests/api.test.js           # Jest + Supertest API integration suite
│   ├── render.yaml                 # Render web service blueprint
│   ├── package.json & package-lock.json
│   └── .env.example                # Safe placeholder environment template
├── documentation/                  # Architecture, API, Design, Deployment docs & Postman collection
├── .gitignore
└── README.md
```

---

## System Architecture

```text
Flutter App (Android / iOS)
  ├── Runtime Config (`AppConfig`: USB `127.0.0.1:5050` | Emulator `10.0.2.2:5050` | HTTPS Production)
  ├── Local Device Services (`Geolocator`, `HomeWidget`, `FlutterLocalNotifications`, `OsmMapPreview`)
  └── HTTPS / HTTP JSON (`ApiClient` with 20s TTL cache, dedup, cold-start timeout handling)
         │
         ▼
Node.js + Express API (`0.0.0.0:PORT`)
  ├── Security Middleware (`helmet`, CORS, `sanitizeRequest`, rate limiters, JWT `tokenVersion` check)
  ├── MongoDB / MongoDB Atlas (`pg_finder` — Users, PgListings `2dsphere`, Favourites, Notifications, DeviceTokens, PgReports)
  ├── OpenStreetMap / Overpass & Nominatim (External Tamil Nadu PG lookup & deduplication)
  └── Optional External Integrations:
        ├── Cloudinary (`pg_app/listings` image upload, EXIF strip, thumbnail generation)
        ├── SMTP / Nodemailer (6-digit OTP email delivery for Password & Legacy Recovery)
        └── Firebase Admin FCM (Remote push notifications on newly published PG listings)
```

---

## Installation & Local Setup

### Prerequisites
- **Node.js** `>= 22.0.0` & **npm**
- **MongoDB** (Local Community Server on `127.0.0.1:27017` or a MongoDB Atlas cluster URI)
- **Flutter SDK** (`>= 3.x`) & **Android SDK**

### 1. Node.js Backend Setup
```powershell
cd backend
npm ci
Copy-Item .env.example .env
```
Update `backend/.env` with your local `MONGODB_URI`, a strong `JWT_SECRET` (at least 32 characters for production), and (only for local development) `DEMO_SEED_PASSWORD`:
```powershell
# Optional: seed local Chennai demo listings and evaluation accounts
npm run seed

# Start server on 0.0.0.0:5050
npm start
```
Verify the API health check at `http://127.0.0.1:5050/api/health`.

### 2. MongoDB Configuration
- **Local Development**: Set `MONGODB_URI=mongodb://127.0.0.1:27017/pg_finder`.
- **Production (MongoDB Atlas)**:
  - Use database `pg_finder` on an Atlas cluster (e.g., AWS Mumbai `ap-south-1`).
  - Create a scoped database user (`readWrite` on `pg_finder`) and allowlist your hosting provider's outbound IP/CIDR ranges instead of leaving `0.0.0.0/0` open.
  - Set `MONGODB_URI=mongodb+srv://<username>:<password>@<cluster>.mongodb.net/pg_finder?retryWrites=true&w=majority` in host environment variables only (never commit `.env`).

### 3. Flutter Mobile App Setup
```powershell
cd mobile_app
flutter pub get
```
Default development endpoints resolve automatically via `AppConfig`:
- **Physical Android Phone (USB)**: `http://127.0.0.1:5050/api` (map port with `adb reverse tcp:5050 tcp:5050`).
- **Physical Android Phone (Wi-Fi)**: Set `http://<YOUR_LAPTOP_LAN_IP>:5050/api` inside **Server & Connectivity** (`<..>`).
- **Android Emulator**: `http://10.0.2.2:5050/api`.

Launch the app:
```powershell
flutter run
```

---

## Environment Variable Reference

Complete template lives in [`backend/.env.example`](backend/.env.example):

| Variable | Example / Production Value | Description |
|---|---|---|
| `NODE_ENV` | `development` / `production` | Enables strict production validation & disables demo auth/seeding when `production` |
| `HOST` | `0.0.0.0` | Listener bind host |
| `PORT` | `5050` (auto-set on Render) | HTTP port (`process.env.PORT`) |
| `APP_NAME` | `PG App` | Brand name returned by API |
| `MONGODB_URI` | `mongodb+srv://<user>:<pass>@...` | MongoDB / Atlas URI *(secret)* |
| `JWT_SECRET` | `>= 32` char random hex string | JWT signing secret *(secret)* |
| `JWT_EXPIRES_IN` | `7d` | Token expiration |
| `CORS_ORIGIN` | `*` | Allowed origins |
| `RATE_LIMIT_WINDOW_MS` | `900000` | Rate limit window in ms |
| `RATE_LIMIT_MAX` | `300` | General API max requests/window/IP |
| `AUTH_RATE_LIMIT_MAX` | `30` | Strict auth/recovery max requests/window/IP |
| `ENABLE_DEMO_SEED` | `false` in production | Controls local demo account seeding (`DEMO_SEED_PASSWORD` required when seeding) |
| `ENABLE_EXTERNAL_PLACES` | `true` | Enables external places lookup |
| `EXTERNAL_PLACES_PROVIDER` | `osm_overpass` | Uses free OpenStreetMap/Overpass (`none`, `osm_overpass`, or `google_places`) |
| `CLOUDINARY_CLOUD_NAME` / `API_KEY` / `API_SECRET` | *(optional in dev; needed in prod)* | Persistent photo uploads & thumbnail generation *(secret)* |
| `SMTP_HOST` / `PORT` / `SECURE` / `USER` / `PASS` / `FROM` | *(optional until email recovery enabled)* | Sends 6-digit password & legacy account OTPs *(secret)* |
| `FIREBASE_PROJECT_ID` / `CLIENT_EMAIL` / `PRIVATE_KEY` | *(optional)* | Enables remote FCM push delivery *(secret)* |

---

## API & Project Documentation

- REST API Reference: [`documentation/API_DOCUMENTATION.md`](documentation/API_DOCUMENTATION.md)
- Postman Collection: [`documentation/PG_Finder_Postman_Collection.json`](documentation/PG_Finder_Postman_Collection.json)
- Database Architecture: [`documentation/DATABASE_ARCHITECTURE.md`](documentation/DATABASE_ARCHITECTURE.md)
- Design System: [`documentation/DESIGN_SYSTEM.md`](documentation/DESIGN_SYSTEM.md)
- Deployment & Troubleshooting Guide: [`documentation/DEPLOYMENT_AND_USER_GUIDE.md`](documentation/DEPLOYMENT_AND_USER_GUIDE.md)
- Requirement Matrix & Report: [`documentation/REQUIREMENT_TRACEABILITY_MATRIX.md`](documentation/REQUIREMENT_TRACEABILITY_MATRIX.md), [`documentation/PROJECT_REPORT.md`](documentation/PROJECT_REPORT.md)

---

## Testing Instructions

Run all automated suites before deploying or building release artifacts:

```powershell
# Backend Jest + Supertest integration suite (21 tests)
cd backend
npm test

# Flutter static analysis & widget/unit suite (31 tests)
cd ..\mobile_app
flutter analyze
flutter test
```

---

## Android APK Build & Cloud Deployment Instructions

### Build Android APK
- **Debug APK (Local Testing)**:
  ```powershell
  cd mobile_app
  flutter build apk --debug
  ```
- **Production Release APK** (supply your `mobile_app/android/key.properties` or `PG_APP_KEYSTORE_*` env vars and your live HTTPS backend URL):
  ```powershell
  cd mobile_app
  flutter build apk --release --dart-define=PRODUCTION_API_URL=https://<YOUR_RENDER_HOST>/api
  ```

### Render Cloud Deployment
1. Push the standalone backend deployment repository (or configure Render root directory to `backend/` with [`backend/render.yaml`](backend/render.yaml)):
   - Runtime: Node.js (`>= 22.0.0`)
   - Build Command: `npm ci`
   - Start Command: `npm start`
   - Health Check Path: `/api/health`
2. Set production secrets cleanly inside the Render dashboard (`MONGODB_URI`, `JWT_SECRET`, `CLOUDINARY_*`, `SMTP_*`, optional `FIREBASE_*`, `NODE_ENV=production`, `ENABLE_DEMO_SEED=false`) and leave `PORT` unset so Render injects its port automatically.
3. Wait for `GET https://<YOUR_RENDER_HOST>/api/health` to report `"database": { "connected": true }` before building the production Android APK.

---

## Current Project Limitations

- **Cloud Hosting & External Keys Pending**: `PRODUCTION_API_URL` is not baked into builds until a live Render HTTPS endpoint, MongoDB Atlas CIDR allowlist, Cloudinary keys (`503` on prod image upload if unset), SMTP credentials (`503` on OTP recovery if unset), and Firebase `google-services.json` + Admin keys are configured.
- **Release Signing**: Without `mobile_app/android/key.properties` or `PG_APP_KEYSTORE_*` environment variables, Android builds warn and fall back to debug signing.
- **iOS `.ipa` Builds**: Cannot be compiled on Windows 11 (`flutter build ipa` requires macOS with Xcode and Apple signing profiles).
- **External Directory Coverage**: OpenStreetMap / Overpass PG results depend on public community-mapped POIs and accurately omit unlisted rents or contact numbers rather than fabricating listing data.
