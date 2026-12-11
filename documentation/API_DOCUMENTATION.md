# PG App REST API Documentation

Base URL: `http://localhost:5050/api` (Android Emulator: `http://10.0.2.2:5050/api`)

Importable Postman Collection: [`PG_Finder_Postman_Collection.json`](PG_Finder_Postman_Collection.json)

## Authentication

All protected routes require `Authorization: Bearer <jwt_token>`.

| Method | Endpoint | Access | Description |
|---|---|---|---|
| `POST` | `/auth/register/user` | Public | Register a User account (validates 10-digit phone, DOB >= 13 yrs, youth safety defaults, conditional Studying/Employee fields) |
| `POST` | `/auth/register/owner` | Public | Register a PG Owner account and publish initial PG listing |
| `POST` | `/auth/login` | Public | Sign in with email, password, and strict backend role verification |
| `POST` | `/auth/forgot-password` | Public | Request 6-digit SMTP email recovery OTP (supports forgotten passwords and legacy passwordless accounts; returns `503` if SMTP unconfigured) |
| `POST` | `/auth/verify-recovery-code` | Public | Verify 6-digit recovery OTP with 5-attempt lockout protection |
| `POST` | `/auth/reset-password` | Public | Reset or establish password, invalidate OTP, and increment `tokenVersion` to revoke prior JWTs |
| `GET` | `/auth/me` | Auth | Fetch current authenticated user/owner profile |
| `POST` | `/auth/logout` | Auth | Deactivate optional `deviceToken` and confirm sign out |
| `DELETE` | `/auth/account` | Auth | Delete authenticated account and cascade owned listings/favourites |

## Profiles

| Method | Endpoint | Access | Description |
|---|---|---|---|
| `GET` | `/users/profile` | User | Get authenticated user profile |
| `PATCH` | `/users/profile` | User | Update user profile, education/employment details, preferences & privacy settings |
| `DELETE` | `/users/profile` | User | Delete authenticated User account & cascade favourites |
| `GET` | `/owners/profile` | Owner | Get authenticated owner profile |
| `PATCH` | `/owners/profile` | Owner | Update owner contact/profile details |
| `DELETE` | `/owners/profile` | Owner | Delete authenticated PG Owner account & cascade properties |

## PG Listings & Comparison

| Method | Endpoint | Access | Description |
|---|---|---|---|
| `GET` | `/pgs` | Optional Auth | Paginated search & multi-filter (`q`, `location`, `minRent`, `maxRent`, `gender`, `roomType`, `foodAvailable`, `sharingType`, `amenities`, `lat`, `lng`, `radiusKm`, `sort`) |
| `GET` | `/pgs/nearby` | Optional Auth | MongoDB `$geoNear` geospatial discovery (`lat`, `lng`, `radiusKm` default 5) |
| `GET` | `/pgs/:id` | Optional Auth | Detailed PG listing with distance & Smart Match score when available |
| `POST` | `/pgs` | Owner | Create new PG listing and trigger New PG notification for registered users |
| `PATCH` | `/pgs/:id` | Owner | Update owned PG listing (ownership verified; no duplicate New PG push) |
| `DELETE` | `/pgs/:id` | Owner | Delete owned PG listing, cascade favourites/reports & best-effort photo cleanup |
| `GET` | `/owners/pgs` | Owner | List PGs belonging to authenticated owner |
| `POST` | `/pgs/compare` | Optional Auth | Side-by-side comparison payload for 2–6 PG IDs |
| `POST` | `/pgs/:id/report` | Auth | Submit a listing safety/accuracy report |

## Favourites (Privacy-Protected)

| Method | Endpoint | Access | Description |
|---|---|---|---|
| `GET` | `/favourites` | User | List user's saved PG listings |
| `POST` | `/favourites/:pgId` | User | Idempotently save PG to favourites and atomically increment `favouriteCount` |
| `DELETE` | `/favourites/:pgId` | User | Remove PG from favourites and atomically decrement `favouriteCount` |
| `GET` | `/owners/pgs/:pgId/favourite-count` | Owner | Returns **only** `{ pgId, pgName, favouriteCount }` for owned PG (zero user PII) |

## Uploads, Smart Match, Notifications & Quotes

| Method | Endpoint | Access | Description |
|---|---|---|---|
| `POST` | `/uploads/images` | Public/Auth | Upload up to 8 images (JPEG/PNG/WebP, max 5MB each) to Cloudinary (`thumbnailUrl` + EXIF stripped) or local `/uploads` |
| `DELETE` | `/uploads/images` | Owner | Delete uploaded Cloudinary/local image asset after owner isolation check |
| `POST` | `/recommendations/match` | Optional Auth | Weighted rule-based Smart PG Match scoring (0–100) sorted descending |
| `POST` | `/notifications/register-device` | Auth | Register/update FCM device token tied to user & role |
| `GET` | `/notifications` | Auth | Fetch notification history for authenticated account's role |
| `GET` | `/quotes/today` | Public | Deterministic daily motivational quote from 55-quote pool |
| `GET` | `/health` | Public | API, MongoDB connection, Cloudinary, Firebase, external places, and email recovery status |
