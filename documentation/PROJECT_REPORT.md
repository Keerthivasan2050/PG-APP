# PG App — Project & Security Report

**Client:** Plant Green Inertia Private Limited (PGI)  
**Platform:** Flutter (Android & iOS) + Node.js / Express.js + MongoDB

## 1. Architecture Overview

- **Mobile Client (`mobile_app`)**: Material Design 3 with custom Indigo/Purple/Ocean/Emerald/Coral palette, Provider state management (`ThemeProvider`, `AuthProvider`, `PgProvider`, `OwnerProvider`), `FlutterSecureStorage` for JWT persistence, `SharedPreferences` for non-sensitive preferences & recently viewed cache, and native Kotlin `AppWidgetProvider` (`QuoteWidgetProvider`) via `home_widget`.
- **REST API (`backend`)**: Express 4.x modular MVC architecture with Mongoose ODM, `bcryptjs` (12 rounds), JWT bearer authentication, `express-validator`, `helmet`, `express-rate-limit`, recursive NoSQL injection sanitization (`$`/`.` key stripping), Multer 2.x memory image validation, and conditional Cloudinary / Firebase Admin integrations.
- **Database (`MongoDB`)**: Collections for `users`, `pglistings` (with `2dsphere` geospatial index and text search index), `favourites` (compound unique `{ userId, pgId }` index), `devicetokens`, `notifications`, and `pgreports`.

## 2. Security & Privacy Controls

1. **Authentication & RBAC**: Passwords hashed via `bcryptjs` (`select: false` on `passwordHash`). Every protected endpoint enforces `requireAuth` and `requireRole('user' | 'owner')` server-side.
2. **Owner Data Isolation**: `PATCH /api/pgs/:id`, `DELETE /api/pgs/:id`, and `GET /api/owners/pgs/:pgId/favourite-count` verify `pg.ownerId === req.user._id`, returning HTTP `403` otherwise.
3. **Resident PII Protection**: `GET /api/owners/pgs/:pgId/favourite-count` returns strictly `{ pgId, pgName, favouriteCount }`, never exposing user names, emails, phones, or addresses.
4. **Public Safeguards**: Demo listings are clearly marked (`isDemo: true`, fictional contacts), property reporting is enabled (`POST /api/pgs/:id/report`), and enquiry safety reminders are shown on PG details.
5. **Upload Hardening**: Only JPEG, PNG, and WebP MIME types up to 5 MB per file (max 8 files) are accepted.

## 3. Smart PG Match Algorithm (Rule-Based)

Transparent 100-point weighted scoring:
- Budget Match: `30` pts
- Location Match (geospatial or corridor): `25` pts
- Room Type Match (AC / Non-AC): `15` pts
- Food Availability Match: `10` pts
- Sharing Type Match: `10` pts
- Amenities Match: `10` pts

Classifications: `90–100%` Excellent Match, `75–89%` Great Match, `60–74%` Good Match, `<60%` Limited Match.

## 4. Production Deployment Architecture (GitHub + Render + MongoDB Atlas + Cloudinary)

- **Source Repository**: `https://github.com/Keerthivasan2050/pg-app-backend.git` (`main` branch, `render.yaml` Blueprint in repository root).
- **Database**: MongoDB Atlas M0 (`PGApp` cluster, Mumbai `ap-south-1`, database `pg_finder`) with `2dsphere`, compound, and unique email/favourite indexes.
- **Persistent Image Storage**: Cloudinary (`CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`) over HTTPS. In `NODE_ENV=production`, `/api/uploads/images` rejects uploads with HTTP `503` (`CLOUD_STORAGE_UNCONFIGURED`) if Cloudinary is unconfigured so images are never lost on ephemeral container restarts.
- **Account & Property Lifecycle**: Owners can create, edit, pause/publish (`published`, `paused`, `draft`), and delete (`DELETE /api/pgs/:id`) their properties; both User and Owner accounts can permanently delete their account and cascade owned/saved data (`DELETE /api/auth/account`).
- **Required Render Environment Variables** *(values managed privately in Render Dashboard)*:
  - `NODE_ENV=production`, `HOST=0.0.0.0`, `PORT` *(auto-injected by Render)*, `APP_NAME=PG App`
  - `MONGODB_URI`, `JWT_SECRET` (`>= 32` random chars), `JWT_EXPIRES_IN=7d`, `CORS_ORIGIN=*`
  - `ENABLE_DEMO_SEED=false`, `ENABLE_EXTERNAL_PLACES=true`, `EXTERNAL_PLACES_PROVIDER=osm_overpass`
  - `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`
  - `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY`
  - `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM`

## 5. Troubleshooting & Mobile APK Guide

- **Emulator vs. Physical Device vs. Laptop Browser**: `http://10.0.2.2:5050/api` is Android emulator loopback routing; physical Android phones default to `http://127.0.0.1:5050/api` (works via USB `adb reverse tcp:5050 tcp:5050`) or your laptop Wi-Fi LAN IPv4 configured in Server Settings (`<..>`).
- **Render Free Tier Cold Starts**: Free Render instances sleep after 15 minutes of inactivity; the first API call after idle may take up to ~50–60 seconds (`ApiClient` cloud timeout is `65s` and health check timeout is `60s`).
- **Installing `PG_App.apk`**: Enable **Install unknown apps** for your file manager on Android, open `PG_App.apk`, install, grant location permission when prompted (or select a Tamil Nadu district manually), and sign in with your registered email and password (or use **Forgot Password?** to recover an account or set a password for a legacy account).
