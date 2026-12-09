# SafeStay Sikar

A student housing and rental marketplace for Sikar, Rajasthan. Students and parents
search hostels, PGs, rooms and flats near coaching areas, compare them, schedule
visits and send booking requests. Owners list and manage properties. Admins approve
listings, verify owners and properties, and handle reports.

- **Web app (installable PWA):** https://ali0687.github.io/safestay-sikar/
- **Android APK:** https://github.com/ali0687/safestay-sikar/releases/download/apk-latest/SafeStay-Sikar.apk

## What's in it

| Area | Screens |
| --- | --- |
| Student | Splash, onboarding, email OTP login, profile setup, home, search (list + map, filters, sort), property detail, schedule visit, booking request, favourites + compare, my bookings/visits, notifications, saved searches with alerts, roommate finder, profile & settings, Hindi/English |
| Owner | Become an owner, dashboard, 8-step add/edit property, my properties (pause, mark full, submit), enquiries & visit requests, booking requests (accept, reject, ask to visit, suggest room, mark unavailable, complete), ID verification upload |
| Admin | Overview KPIs and charts, properties (approve, reject, suspend, verify, feature, duplicates, delete), owners (view docs, verify), users (block, roles), bookings, enquiries & visits, reviews, reports, locations & coaching centres, facilities, content pages & announcements, settings, activity log |

Sikar-specific: search near a coaching centre with walking distance, budget filter,
girls-only filters, safety details (CCTV, warden, gate timings, female staff), roommate finder.

## Honesty rules built into the code

- **Demo data is labelled.** All 37 seed listings have `is_demo = true`, a "Sample listing"
  badge, placeholder phone numbers (90000xxxxx) and "Sample picture" images. Coaching centre
  records are sample search points, not partners.
- **No fake verification.** The Verified badge is set only by an admin through
  `admin_verify_property`, which refuses demo or unapproved listings. Editing name, address,
  location or gender sends the listing back to review and removes the badge.
- **No fake OTP.** Login uses Supabase Auth. Phone OTP and Google buttons only appear when
  an admin turns them on after configuring the provider.
- **No fake payments.** `payments_enabled` is false. The app shows "pay the owner directly"
  instructions and never a success screen without a real gateway.
- **Phone numbers stay private.** Owner numbers live in `property_contacts`, which anonymous
  users cannot read. Logged-in users get a number only through `reveal_contact`, which is
  logged and rate-limited (40 a day).

## Quick start

See [docs/SETUP.md](docs/SETUP.md) for the full Supabase setup.

```bash
cp .env.example .env        # fill in VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY
npm install
npm run dev                 # http://localhost:5173
npm run build               # type check + production build into dist/
```

## Docs

- [docs/SETUP.md](docs/SETUP.md): Supabase, auth, admin account, deploy, APK, testing
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): stack, folders, database schema, security model, screen map
- [docs/API.md](docs/API.md): every RPC function and table the app uses

## Tech

Vite + React 19 + TypeScript + Tailwind v4, TanStack Query, React Router (hash routes for
GitHub Pages), Leaflet + OpenStreetMap, Supabase (Postgres, Auth, Storage, RLS), Capacitor for Android.
