# PG App — MongoDB Database Architecture

Developed for **Plant Green Inertia Private Limited (PGI)**.

## 1. Collections & Relationships

```mermaid
erDiagram
    USERS ||--o{ PG_LISTINGS : "owns (ownerId)"
    USERS ||--o{ FAVOURITES : "saves (userId)"
    PG_LISTINGS ||--o{ FAVOURITES : "saved_in (pgId)"
    USERS ||--o{ DEVICE_TOKENS : "registers (userId)"
    USERS ||--o{ NOTIFICATIONS : "receives (recipientId)"
    USERS ||--o{ PG_REPORTS : "submits (reporterId)"
    PG_LISTINGS ||--o{ PG_REPORTS : "reported_for (pgId)"
```

## 2. Schemas & Indexes

### `users`
- Primary key: `_id` (`ObjectId`)
- `role`: `'user' | 'owner'` (indexed)
- `email`: unique lowercase index (`{ email: 1 }, { unique: true }`)
- `passwordHash`: bcryptjs hash (cost 12, `select: false`)
- `tokenVersion`: integer session counter incremented on password reset/setup to immediately revoke prior JWT tokens (`select: false` in `toJSON`)
- `passwordChangedAt`: timestamp of last password change or recovery setup
- `passwordRecovery`: `{ otpHash (HMAC-SHA256, select: false), expiresAt, attempts (max 5), lastRequestedAt (60s cooldown) }`
- `dateOfBirth`, `phone` (`^\d{10}$`), `address`, `gender`, `occupation`
- `educationDetails` (`institution`, `course`, `yearOfStudy`)
- `employmentDetails` (`companyName`, `yearsOfExperience`)
- `preferences` (Smart PG Match defaults, notification toggles, themeMode, language)
- `privacySettings` (`showContactOnEnquiry`, `allowLocationPersonalisation`)
- Compound index: `{ role: 1, createdAt: -1 }`

### `pglistings`
- Primary key: `_id` (`ObjectId`)
- `ownerId`: ref `User` (indexed)
- `pgName`, `description`, `businessContact` (`phone`, `email`, `enquiryHours`)
- `address`: `{ line1, locality (indexed), city (indexed), state, pincode, fullAddress }`
- `location`: GeoJSON `Point` (`[longitude, latitude]`) with `2dsphere` geospatial index
- `minRent`, `maxRent`, `securityDeposit` (optional), `totalRooms` (optional), `availableRooms` (optional), `houseRules` (optional), `genderCategory`, `sharingTypes`, `roomTypes`, `foodAvailable`, `amenityTags`
- `photos`: `[{ url, thumbnailUrl, publicId, caption, order }]`
- `favouriteCount`: atomic counter (`>= 0`)
- `status`: `'published' | 'draft' | 'paused'`
- `newPgNotificationSent`: boolean guard preventing duplicate push alerts on edit
- Indexes:
  - `{ location: '2dsphere' }`
  - `{ status: 1, minRent: 1, genderCategory: 1, foodAvailable: 1 }`
  - Text index on `pgName`, `address.locality`, `address.fullAddress`, `description`

### `favourites`
- `userId`: ref `User`
- `pgId`: ref `PgListing`
- Unique compound index: `{ userId: 1, pgId: 1 }, { unique: true }`
- Prevents duplicate favourite records and keeps `PgListing.favouriteCount` accurate via atomic `$inc`.

### `devicetokens`
- `userId`: ref `User`, `role`: `'user' | 'owner'`, `token` (unique), `platform`, `active`, `lastSeenAt`
- Compound index: `{ role: 1, active: 1 }`

### `notifications`
- `recipientId`, `targetRole`, `type` (`NEW_PG` | `DAILY_QUOTE` | `SYSTEM`), `title`, `body`, `data`, `deliveryStats`
- Compound index: `{ targetRole: 1, createdAt: -1 }`

### `pgreports`
- `pgId`: ref `PgListing`, `reporterId`: ref `User`, `reason`, `details`, `status`
