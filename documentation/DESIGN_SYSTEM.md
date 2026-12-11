# PG App Visual Design System

Developed for **Plant Green Inertia Private Limited (PGI)**.

## 1. Brand Identity & Aesthetic Direction

- **Name**: PG App
- **Tagline**: *Find your perfect place to stay*
- **Design Language**: Modern commercial travel & accommodation discovery platform — crisp elevated surfaces, vibrant gradient accents, tactile rounded cards (`16px–24px`), glassmorphic overlays, high-legibility typography, and purposeful micro-interactions.

## 2. Colour Palette

| Token | Hex | Usage |
|---|---|---|
| Primary Indigo | `#4F46E5` | Primary brand actions, active tabs, primary gradient start |
| Royal Purple | `#7C3AED` | Hero gradients, Smart Match accent, owner highlights |
| Ocean Blue | `#0EA5E9` | Location badges, map pins, secondary info chips |
| Turquoise | `#14B8A6` | Verified/Amenities tags, fresh accents |
| Emerald Green | `#10B981` | Food available, Boys/Available badges, success states, >=75% match |
| Coral Pink | `#F43F5E` | Favourite heart active state, Girls/Special badges, error states |
| Golden Amber | `#F59E0B` | Featured banners, motivational quotes, 60–74% match |
| Light Background | `#F8FAFC` | Light scaffold background |
| Dark Background | `#0F172A` | Dark scaffold background |
| Primary Text (Light) | `#1E293B` | High-contrast headings and body text |

### Signature Gradients
- **Brand Hero**: `#4F46E5` -> `#7C3AED`
- **Discovery Banner**: `#0EA5E9` -> `#4F46E5`
- **Smart Match**: `#7C3AED` -> `#EC4899` / `#F43F5E`
- **Quote Card**: `#F59E0B` -> `#F43F5E`
- **Owner Card**: `#14B8A6` -> `#0EA5E9`

## 3. Typography

- **Primary Font Family**: `Poppins` (Headings, Prices, Display) & `Inter` (Body, Forms, Metadata) via `google_fonts` with clean fallback.
- **Scale**:
  - Display: `28sp` SemiBold/Bold
  - Headline: `22sp` Bold
  - Title: `18sp` SemiBold
  - Subtitle: `15sp` Medium
  - Body: `14sp` Regular
  - Caption / Badge: `12sp` Medium/SemiBold

## 4. Layout, Spacing & Elevation

- **Spacing Grid**: `4, 8, 12, 16, 20, 24, 32` px.
- **Card Radius**: `20px` for PG cards, `16px` for form inputs & chips, `28px` for modal bottom sheets.
- **Touch Targets**: Minimum `48x48` dp for interactive controls.
- **Shadows**: Soft indigo-tinted ambient elevation (`rgba(79, 70, 229, 0.08)`).
- **Glassmorphism**: Translucent Frosted pills (`rgba(15, 23, 42, 0.45)` + `BackdropFilter` blur `10`) over property imagery for rent/gender badges and hero buttons.

## 5. Core Reusable Components

- `GradientButton` (scale tap animation + loading spinner)
- `GlassBadge` & `CategoryChip`
- `PgPropertyCard` (Hero image, carousel/cached photo, gradient scrim, animated heart, compare toggle, Smart Match ring)
- `PgShimmerCard` (skeleton loading state)
- `EmptyStateView` (illustrated empty state + action CTA)
- `SmartMatchGauge` (animated circular progress indicator + breakdown bars)
- `DailyQuoteBanner` (shared between User & Owner Home)
- `AnimatedBottomNav` (pill indicator + smooth icon transition)
