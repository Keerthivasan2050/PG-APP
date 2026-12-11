# PG App — Requirement Traceability Checklist

| # | Requirement | Status | Implementation / Verification Notes |
|---|---|---|---|
| 1 | Project folder structure (`mobile_app`, `backend`, `documentation`, `README.md`) | Completed | Created cleanly under `PG_App/` |
| 2 | Premium UI/UX design system (Palette, Poppins/Inter, Material 3, Light & Dark themes) | Completed | `app_colors.dart`, `app_theme.dart`, `DESIGN_SYSTEM.md` |
| 3 | Animated Splash Screen & 3-slide Onboarding with persistence | Completed | `splash_screen.dart`, `onboarding_screen.dart` |
| 4 | Role Selection, Login, User Registration (conditional fields), Owner Registration | Completed | `role_selection_screen.dart`, `login_screen.dart`, `user_register_screen.dart`, `owner_register_screen.dart` |
| 5 | Backend JWT auth, bcrypt hashing, strict server-side role verification | Completed | `authController.js`, `auth.js`, verified by Jest tests |
| 6 | User Dashboard (Home, All PG, Favourites, Profile) | Completed | `user_shell.dart` & 4 tab screens |
| 7 | Nearby PG discovery (5 km MongoDB `$geoNear`) + manual location + empty message | Completed | `pgController.js`, `location_service.dart`, `user_home_screen.dart` |
| 8 | Debounced search, combined filters, sort, grid/list view, pagination, pull-to-refresh | Completed | `all_pgs_screen.dart`, `pgController.js`, verified by Jest tests |
| 9 | PG Details screen (Hero, swipeable carousel, full-screen gallery, amenities, map, share, report) | Completed | `pg_details_screen.dart` |
| 10 | Favourites persistence, duplicate prevention, side-by-side comparison | Completed | `favouriteController.js`, `favourites_screen.dart`, `compare_pgs_screen.dart` |
| 11 | User Profile view & MongoDB edit, theme, Tamil/English, privacy settings | Completed | `user_profile_screen.dart`, `profileController.js` |
| 12 | Owner Dashboard (Home, Favourites, Profile), Edit PG, Manage Photos, ownership check | Completed | `owner_shell.dart`, `owner_home_screen.dart`, `owner_edit_pg_screen.dart` |
| 13 | Strict Owner Favourites privacy (aggregate count only, zero user PII) | Completed | `getOwnerPgFavouriteCount`, `owner_favourites_screen.dart`, Jest verified |
| 14 | Daily Motivational Quote (55 quotes, deterministic local date, 8:00 AM local notification) | Completed | `quotes.js`, `daily_quotes.dart`, `notification_service.dart` |
| 15 | Native Android Home Screen Widget (`AppWidgetProvider` + offline date refresh + tap-to-open + light/dark) | Completed | `QuoteWidgetProvider.kt`, `quote_widget_layout.xml`, `quote_widget_info.xml`, `home_widget_service.dart` |
| 16 | Smart PG Match (weighted 100-pt rule-based scoring, circular gauge, explanations, sorted) | Completed | `smartMatchService.js`, `smart_match_screen.dart`, `smart_match_gauge.dart` |
| 17 | 15+ Chennai demo PG listings across 11 localities + bundled offline fallback images | Completed | `scripts/seed.js` (16 listings), `assets/images/fallback_pg_*.jpg` |
| 18 | Push notifications via FCM & Cloudinary cloud image storage | Externally Credentialed | Full integration implemented; activates with `google-services.json` + Firebase service account + Cloudinary keys; local notifications active and production image uploads enforce `503` without Cloudinary |
| 19 | Interactive PG location map preview & discovery | Completed (OpenStreetMap) | `OsmMapPreview` renders map tiles via OpenStreetMap; Overpass API & dataset cover 38 Tamil Nadu districts without Google Maps SDK fees; unused `google_maps_flutter` removed |
| 20 | Password recovery & legacy passwordless account recovery | Implemented (SMTP Required Live) | Cryptographic 6-digit OTP email flow, HMAC-SHA256 hash storage, 5-attempt lockout, 60s cooldown, and `tokenVersion` JWT revocation; tested end-to-end with test transport; live SMTP awaits owner credentials |
| 21 | Signed Android Play Store & iOS `.ipa` releases | Externally Credentialed / OS Blocked | Release keystore config added (`key.properties` / env vars) without overwriting debug APK; `.ipa` build blocked on Windows (requires macOS + Xcode) |
| 22 | Bookings, Ratings/Reviews, and In-App Chat | Future Enhancement (Out of Original Scope) | Not in original PG App requirements; documented cleanly as post-release scope |
