# Setup, deploy and testing

## 1. Supabase database

1. Open your project → **SQL Editor** → **New query**.
2. Paste the whole of `supabase/ALL_IN_ONE.sql` and press **Run**.
   It is the four migrations plus seed data in order:
   `0001_schema.sql` → `0002_functions.sql` → `0003_api.sql` → `0004_security.sql` → `seed.sql`.
   You can also run them one by one in that order.
   **Warning:** `0001` drops the tables of the old v1 app (`hostels`, `visit_requests`,
   `owner_applications`) and any earlier version of these tables.
3. Check: `select count(*) from properties;` should return 37.

## 2. Login by email code

Supabase sends a magic link by default. To send a 6-digit code instead:

1. **Authentication → Emails → Magic Link** template: put `{{ .Token }}` in the body, e.g.
   `<p>Your SafeStay code is <b>{{ .Token }}</b>. It expires in 1 hour.</p>`
2. **Authentication → URL Configuration:** set Site URL to
   `https://ali0687.github.io/safestay-sikar/` and add it to Redirect URLs.
3. Supabase's built-in mailer is limited to a few emails per hour. Before launch, add your
   own SMTP (Authentication → SMTP Settings), e.g. Resend, Brevo or Amazon SES.

Optional:
- **Mobile OTP:** Authentication → Providers → Phone, connect an SMS provider (Twilio,
  MessageBird, Vonage, or an Indian DLT-registered gateway via a Send SMS hook). Then in the
  app go to Admin → Settings and turn on "Mobile OTP".
- **Google:** Authentication → Providers → Google with a Google Cloud OAuth client. Then
  turn on "Google" in Admin → Settings.

## 3. Make yourself admin

1. Sign up in the app with your email.
2. In Supabase → **Authentication → Users**, copy your user's UID.
3. SQL Editor: `insert into user_roles (user_id, role) values ('<your uid>', 'admin');`
4. Reload the app. Profile → **Admin panel** appears (or open `#/admin`).

## 4. Environment variables

`.env` (never commit it):

```
VITE_SUPABASE_URL=https://<project>.supabase.co
VITE_SUPABASE_ANON_KEY=<publishable / anon key>
```

Only the publishable (anon) key goes in the app. **Never** put the `service_role` /
secret key in the app, in GitHub, or in chat.

## 5. Deploy

- **Web:** every push to `main` runs `.github/workflows/deploy.yml` and publishes to
  GitHub Pages. The Supabase URL and anon key are set in the workflow env.
- **Android APK:** `.github/workflows/apk.yml` builds a debug APK with Capacitor and
  attaches it to the `apk-latest` release. For Play Store, create a signing key, add it as
  GitHub secrets, and switch the workflow to `assembleRelease` / `bundleRelease`.
- **iPhone:** open the web app in Safari → Share → Add to Home Screen. An App Store build
  needs a Mac with Xcode (`npx cap add ios`) and an Apple developer account (₹8,700/year).

## 6. Testing

Database rules (needs a local Postgres 15+; tests run against a Supabase auth/storage stub):

```bash
PGHOST=/tmp/pg PGPORT=5433 PGUSER=postgres supabase/tests/run.sh   # prints ALL TESTS PASSED
```

The tests cover: anonymous search, contact number protection, owner edit guards, the submit →
approve → verify flow, verified badge refusal on demo listings, the full booking lifecycle with
bed counts, review eligibility, reports and rate limits, re-review after edits, and blocking.

Front end: `npm run build` (type check + build), then `npm run preview` and click through.

### Manual test script

1. Open the app logged out: search, filters, map, property detail all work; phone number is hidden.
2. Log in as a student: favourite two listings and compare; schedule a visit; send a booking request.
3. Log in with a second email, choose "Property owner": add a property through the 8 steps, submit.
4. As admin: approve it, mark it verified; check it appears in search with the badge.
5. As the student: request that property; as the owner: accept; as the student: confirm.
   Available beds drop by one.

## 7. Before public launch

- Replace the [DRAFT] privacy policy and terms (Admin → Content) with text reviewed by a lawyer.
- Delete or hide demo listings: `update properties set status='paused' where is_demo;`
- Set support phone and email in Admin → Settings.
- Check locality and coaching coordinates on a map (they are approximate).
