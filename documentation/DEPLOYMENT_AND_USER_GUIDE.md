# PG App — Deployment, Environment, Testing & User Guide

Developed for **Plant Green Inertia Private Limited (PGI)**.

---

## 1. Environment Variable Reference (Backend)

Non-secret configuration used by `pg-app-backend`:

| Variable | Value / Format | Purpose |
|---|---|---|
| `NODE_ENV` | `production` | Enables production validation, disables demo seeding & demo login |
| `HOST` | `0.0.0.0` | Binds Express server on all container interfaces |
| `PORT` | *(Auto-assigned by Render)* | Web service HTTP listener port (`5050` in local dev) |
| `APP_NAME` | `PG App` | Public API service branding |
| `MONGODB_URI` | `mongodb+srv://.../pg_finder?...` | MongoDB Atlas connection string *(keep secret)* |
| `JWT_SECRET` | `>= 32` random chars | HS256 JWT signing secret *(keep secret)* |
| `JWT_EXPIRES_IN` | `7d` | Bearer token lifetime |
| `CORS_ORIGIN` | `*` | Mobile API origin policy (`credentials: false` when `*`) |
| `RATE_LIMIT_WINDOW_MS` | `900000` | 15-minute API rate-limit window |
| `RATE_LIMIT_MAX` | `300` | General API requests per window per IP |
| `AUTH_RATE_LIMIT_MAX` | `30` | Strict auth/login/registration attempts per window |
| `MAX_IMAGE_SIZE_MB` | `5` | Max size per image upload |
| `MAX_IMAGES_PER_UPLOAD` | `8` | Max files per upload batch |
| `ENABLE_DEMO_SEED` | `false` | Strictly disabled in production |
| `ENABLE_EXTERNAL_PLACES` | `true` | Enables Tamil Nadu OpenStreetMap / Overpass discovery |
| `EXTERNAL_PLACES_PROVIDER` | `osm_overpass` | Public places provider |
| `CLOUDINARY_CLOUD_NAME` / `API_KEY` / `API_SECRET` | Cloudinary keys *(keep secret)* | Persistent property image storage & auto-optimised thumbnails over HTTPS |
| `FIREBASE_PROJECT_ID` / `CLIENT_EMAIL` / `PRIVATE_KEY` | Firebase Admin credentials *(keep secret)* | Remote FCM push notifications |
| `SMTP_HOST` / `SMTP_PORT` / `SMTP_USER` / `SMTP_PASS` / `SMTP_FROM` | Verified SMTP provider credentials *(keep secret)* | Sends 6-digit password & legacy account recovery codes (`PASSWORD_RECOVERY_TTL_MINUTES=10`) |

---

## 2. Cloud Deployment Guide (GitHub + MongoDB Atlas + Render + Cloudinary + SMTP + Firebase)

1. **GitHub (`Keerthivasan2050/pg-app-backend`)**: Synchronised deployment repository with `src/`, `scripts/`, `tests/`, `render.yaml`, `package.json` (`engines.node >= 22.0.0`), `package-lock.json`, `jest.config.js`, `.env.example`, `.gitignore`, and `README.md` with `0` production npm audit vulnerabilities (Google Sign-In completely removed).
2. **MongoDB Atlas (`PG App` / `PGApp` / `pg_finder`)**:
   - M0 free cluster in **AWS Mumbai (`ap-south-1`)**.
   - Create a database user scoped to `readWrite` on `pg_finder` (rotate any exposed password before production go-live).
   - Under **Security -> Network Access**, add the exact CIDR ranges listed in Render's **Connect -> Outbound** tab (avoid unrestricted `0.0.0.0/0`).
3. **Cloudinary (Free Tier)**: Create a free programmable media account and add `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and `CLOUDINARY_API_SECRET` in Render. Without Cloudinary, production rejects `/api/uploads/images` with HTTP `503 CLOUD_STORAGE_UNCONFIGURED` instead of storing photos on ephemeral disk.
4. **Password Recovery & Legacy Account Setup (SMTP)**: Configure `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, and `SMTP_FROM`. Without SMTP, recovery routes safely return HTTP `503 RECOVERY_EMAIL_UNCONFIGURED` rather than faking delivery. Existing passwordless accounts created before Google Sign-In removal can set a password through `Forgot Password?` while preserving their `_id`, role, favourites, and PG listings.
5. **Render (`pg-app-backend`)**:
   - Node runtime (`Node >= 22.0.0`), branch `main`, Build Command `npm ci`, Start Command `npm start`, Health Check Path `/api/health`, Free plan.
   - Verify no manual `PORT` variable is forcing `5050` in production so Render injects its dynamic `PORT` automatically alongside `HOST=0.0.0.0`.
6. **Android Release Signing**: Release builds load `mobile_app/android/key.properties` or `PG_APP_KEYSTORE_*` environment variables; without them, `build.gradle.kts` warns and falls back to debug signing (not Play Store ready).

---

## 3. Automated Testing Report (Verified Locally)

- **Deployment Repository (`pg-app-backend`) & Main Backend (`PG_App\backend`)**: `npm test` — `20 passed, 20 total` (`tests/api.test.js`), `npm audit --omit=dev` — `0` vulnerabilities.
- **Flutter (`PG_App\mobile_app`)**: `flutter analyze` — `No issues found!`; `flutter test` — `27/27 All tests passed!`.
- **Cloud HTTPS / Live Cloudinary / Live SMTP / Live FCM Verification**: Externally blocked until private Render, Atlas CIDR, Cloudinary, SMTP, and Firebase credentials (`google-services.json` + Admin key) are configured by the project owner.

---

## 4. Troubleshooting Guide

- **Physical Device Connection (USB vs. Wi-Fi)**:
  - Physical Android phones default to `http://127.0.0.1:5050/api` (works over USB with `adb reverse tcp:5050 tcp:5050`), whereas emulators use `http://10.0.2.2:5050/api`. Over Wi-Fi without USB, enter `http://<Laptop-LAN-IPv4>:5050/api` in Server Settings (`<..>`).
- **Render Free Tier Cold Start**: Free instances sleep after 15 minutes of inactivity and may take up to ~50–60 seconds to wake up. `ApiClient` waits up to `65s` over HTTPS (`60s` for `/api/health`) and performs 1 safe retry on idempotent `GET` requests.
- **Legacy Passwordless Accounts**:
  - Accounts created before Google Sign-In removal without a `passwordHash` can tap **Forgot Password? -> Recover Account Access** to verify email ownership via a 6-digit OTP and set a password while keeping their existing profile, favourites, and PG listings intact.

---

## 5. Mobile User & APK Installation Guide

1. Download or copy `PG_App.apk` onto your Android mobile device.
2. Open the APK file and enable **Allow from this source / Install unknown apps** if prompted by Android.
3. Tap **Install** and open **PG App**.
4. Grant location permission when prompted (or select any of Tamil Nadu's 38 districts manually).
5. Sign in as a **User** or **PG Owner** using your registered email and password (or recover access via **Forgot Password?**).

---

## 6. Future iOS `.ipa` Build Procedure (Requires macOS + Xcode)

Building signed `.ipa` archives is blocked on Windows 11 (`flutter build ipa` is supported on macOS only). When compiling on macOS:

1. Transfer the verified `mobile_app/` folder to a Mac with the latest stable **Xcode**, **CocoaPods**, and **Flutter SDK**.
2. Open `mobile_app/ios/Runner.xcworkspace` in Xcode, confirm Bundle Identifier (`com.pgi.pgfinder.pg_finder`), push notification capabilities (`Push Notifications`, `Background Modes -> Remote notifications`), and Team signing profile under **Signing & Capabilities**.
3. Place your Firebase `GoogleService-Info.plist` inside `mobile_app/ios/Runner/` if enabling FCM on iOS.
4. Run `flutter pub get` and `cd ios && pod install && cd ..`.
5. Build the signed archive with your production backend HTTPS URL:
   ```bash
   flutter build ipa --release \
     --dart-define=PRODUCTION_API_URL=https://<DEPLOYED_RENDER_HOST>/api
   ```
6. Distribute `build/ios/ipa/pg_finder.ipa` via TestFlight / App Store Connect or Ad Hoc provisioning.
