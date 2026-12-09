# SafeStay Sikar

A web app that helps students and parents find safe, verified hostels near coaching
areas in Sikar. It installs on Android and iPhone from the browser ("Add to Home
screen") and can be wrapped for the Play Store.

## What it does
- **Search**: coaching area, girls or boys, must-haves (female warden, CCTV, mess,
  within 10 min walk, biometric gate, verified), budget.
- **Ranked list**: by safety score, then walking time.
- **Hostel page**: safety checklist, location and connectivity, facilities,
  Google Maps, Share with parent on WhatsApp, Book a visit.
- **Parents**: compare saved hostels side by side, checklist for a visit.
- **List hostel**: owners apply; the team visits and verifies.
- Hindi and English.

## Run it
```
npm install
npm run dev      # http://localhost:5173
npm run build    # static files in dist/
```

## Connect the database
1. In Supabase, open SQL Editor, paste `supabase/schema.sql`, Run.
2. Copy `.env.example` to `.env` and fill the URL and anon key
   (Project Settings > API). The anon key is safe in the app because of the
   row level security rules in the schema.
3. Add hostels in Table Editor > hostels, and set `published` to true after the
   team visit. Visit requests and owner applications appear in their tables.

## Before launch
- Replace the approximate area coordinates in `src/places.ts` with points
  checked on Google Maps.
- Remove or keep the sample data in `src/sampleData.ts` (only used when no
  database is connected).
