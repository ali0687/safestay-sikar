-- =====================================================================
-- Sikar student rental marketplace: tables, types, indexes
-- Run in Supabase: SQL Editor > New query > paste > Run (files in order)
-- =====================================================================

create extension if not exists pg_trgm with schema extensions;

-- Old tables from the first prototype (empty apart from test rows)
drop table if exists public.visit_requests cascade;
drop table if exists public.owner_applications cascade;
drop table if exists public.hostels cascade;

-- ---------- Types ----------
create type public.app_role as enum ('student', 'owner', 'admin');
create type public.property_category as enum ('hostel', 'pg', 'room', 'flat', 'apartment');
create type public.gender_pref as enum ('boys', 'girls', 'any');
create type public.sharing_type as enum ('single', 'double', 'triple', 'four', 'entire');
create type public.furnishing as enum ('furnished', 'semi', 'unfurnished');
create type public.listing_status as enum ('draft', 'pending', 'approved', 'rejected', 'paused', 'suspended');
create type public.verification_status as enum ('unverified', 'pending', 'verified', 'rejected');
create type public.booking_status as enum ('pending', 'accepted', 'rejected', 'visit_scheduled', 'confirmed', 'cancelled', 'completed');
create type public.visit_status as enum ('requested', 'accepted', 'rejected', 'completed', 'cancelled');
create type public.enquiry_type as enum ('contact_reveal', 'call_click', 'whatsapp_click', 'message');
create type public.report_status as enum ('open', 'reviewing', 'resolved', 'dismissed');
create type public.rental_term as enum ('short', 'long', 'both');
create type public.eligibility as enum ('students', 'professionals', 'both');

-- ---------- Places ----------
create table public.locations (
  id bigint generated always as identity primary key,
  city text not null default 'Sikar',
  name text not null,
  name_hi text,
  slug text not null unique,
  lat double precision,
  lng double precision,
  is_popular boolean not null default false,
  is_active boolean not null default true,
  sort int not null default 0,
  created_at timestamptz not null default now()
);

create table public.coaching_centres (
  id bigint generated always as identity primary key,
  name text not null,
  slug text not null unique,
  location_id bigint references public.locations(id) on delete set null,
  lat double precision,
  lng double precision,
  is_sample boolean not null default true, -- sample searchable record, not a partnership
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.amenities (
  id text primary key,               -- e.g. 'wifi'
  label text not null,
  label_hi text,
  icon text,
  sort int not null default 0,
  is_active boolean not null default true
);

-- ---------- People ----------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text check (char_length(full_name) <= 80),
  phone text check (phone is null or phone ~ '^\+?[0-9]{10,13}$'),
  email text,
  gender text check (gender in ('male', 'female', 'other')),
  coaching_centre_id bigint references public.coaching_centres(id) on delete set null,
  preferred_location_id bigint references public.locations(id) on delete set null,
  budget_max int check (budget_max is null or budget_max between 0 and 200000),
  accommodation_type public.property_category,
  move_in_date date,
  language text not null default 'en' check (language in ('en', 'hi')),
  onboarded boolean not null default false,
  is_blocked boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.app_role not null,
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create table public.owner_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  business_name text,
  id_type text check (id_type in ('aadhaar', 'pan', 'voter_id', 'driving_licence', 'passport')),
  id_doc_path text,                     -- private storage path
  property_doc_path text,               -- e.g. electricity bill / ownership proof
  verification_status public.verification_status not null default 'unverified',
  verification_note text,
  verified_at timestamptz,
  verified_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------- Properties ----------
create table public.properties (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references public.profiles(id) on delete cascade, -- null only for demo seed rows
  city text not null default 'Sikar',
  name text not null check (char_length(name) between 3 and 120),
  category public.property_category not null,
  description text check (char_length(description) <= 4000),
  address text,
  location_id bigint references public.locations(id) on delete set null,
  lat double precision check (lat is null or lat between -90 and 90),
  lng double precision check (lng is null or lng between -180 and 180),
  gender public.gender_pref not null default 'any',
  furnishing public.furnishing not null default 'furnished',
  bhk smallint check (bhk between 1 and 6),          -- flats only
  eligibility public.eligibility not null default 'students',
  rental_term public.rental_term not null default 'long',
  total_rooms int not null default 0 check (total_rooms >= 0),
  total_beds int not null default 0 check (total_beds >= 0),
  available_beds int not null default 0 check (available_beds >= 0),
  rent_min int not null default 0 check (rent_min >= 0),   -- kept in sync from room_types
  rent_max int not null default 0 check (rent_max >= 0),
  deposit int not null default 0 check (deposit >= 0),
  maintenance int not null default 0 check (maintenance >= 0),
  electricity_charge int check (electricity_charge >= 0),
  electricity_note text,                 -- e.g. 'As per meter, ₹9/unit'
  food_included boolean not null default false,
  food_charge int check (food_charge >= 0),
  brokerage int not null default 0 check (brokerage >= 0),
  other_charges text,
  house_rules text,
  entry_time time,
  exit_time time,
  food_timings text,
  nearby_landmarks text,
  available_from date,
  min_stay_months int not null default 1 check (min_stay_months between 0 and 36),
  max_occupancy int check (max_occupancy >= 0),
  contact_name text,
  contact_visibility text not null default 'on_request' check (contact_visibility in ('on_request', 'hidden')),
  preferred_contact text not null default 'call' check (preferred_contact in ('call', 'whatsapp', 'both')),
  status public.listing_status not null default 'draft',
  status_note text,
  is_verified boolean not null default false,
  verified_at timestamptz,
  is_featured boolean not null default false,
  featured_until timestamptz,
  possible_duplicate_of uuid references public.properties(id) on delete set null,
  views_count int not null default 0,
  contact_clicks int not null default 0,
  is_demo boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  search tsvector generated always as (
    setweight(to_tsvector('simple', coalesce(name, '')), 'A') ||
    setweight(to_tsvector('simple', coalesce(address, '') || ' ' || coalesce(nearby_landmarks, '')), 'B') ||
    setweight(to_tsvector('simple', coalesce(description, '')), 'C')
  ) stored
);
create index properties_status_idx on public.properties (status, city);
create index properties_owner_idx on public.properties (owner_id);
create index properties_location_idx on public.properties (location_id);
create index properties_rent_idx on public.properties (rent_min);
create index properties_search_idx on public.properties using gin (search);
create index properties_name_trgm_idx on public.properties using gin (name extensions.gin_trgm_ops);

-- Private contact numbers: never readable through the public listing.
create table public.property_contacts (
  property_id uuid primary key references public.properties(id) on delete cascade,
  phone text not null check (phone ~ '^\+?[0-9]{10,13}$'),
  whatsapp text check (whatsapp is null or whatsapp ~ '^\+?[0-9]{10,13}$'),
  alternate text check (alternate is null or alternate ~ '^\+?[0-9]{10,13}$'),
  is_demo boolean not null default false,
  updated_at timestamptz not null default now()
);

create table public.room_types (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  sharing public.sharing_type not null,
  rent int not null check (rent between 0 and 500000),
  deposit int not null default 0 check (deposit >= 0),
  total_beds int not null default 0 check (total_beds >= 0),
  available_beds int not null default 0 check (available_beds >= 0 and available_beds <= total_beds),
  ac boolean not null default false,
  attached_bathroom boolean not null default false,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (property_id, sharing, ac)
);
create index room_types_property_idx on public.room_types (property_id);

create table public.property_amenities (
  property_id uuid not null references public.properties(id) on delete cascade,
  amenity_id text not null references public.amenities(id) on delete cascade,
  primary key (property_id, amenity_id)
);
create index property_amenities_amenity_idx on public.property_amenities (amenity_id);

create table public.property_images (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  path text not null,             -- storage path in 'property-media', or 'demo/<file>' for seed images
  caption text,
  sort int not null default 0,
  is_cover boolean not null default false,
  created_at timestamptz not null default now()
);
create index property_images_property_idx on public.property_images (property_id, sort);
create unique index property_images_one_cover on public.property_images (property_id) where is_cover;

create table public.property_videos (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  path text not null,
  sort int not null default 0,
  created_at timestamptz not null default now()
);
create index property_videos_property_idx on public.property_videos (property_id);

-- History of availability changes (drives "availability changed" alerts)
create table public.property_availability (
  id bigint generated always as identity primary key,
  property_id uuid not null references public.properties(id) on delete cascade,
  available_beds_before int,
  available_beds_after int not null,
  changed_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index property_availability_property_idx on public.property_availability (property_id, created_at desc);

-- ---------- Student activity ----------
create table public.favourites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, property_id)
);
create index favourites_property_idx on public.favourites (property_id);

create table public.saved_searches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(name) <= 80),
  params jsonb not null default '{}'::jsonb,
  notify boolean not null default true,
  created_at timestamptz not null default now()
);
create index saved_searches_user_idx on public.saved_searches (user_id);

create table public.enquiries (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  student_id uuid references public.profiles(id) on delete set null,
  owner_id uuid references public.profiles(id) on delete set null,
  type public.enquiry_type not null,
  message text check (char_length(message) <= 1000),
  created_at timestamptz not null default now()
);
create index enquiries_owner_idx on public.enquiries (owner_id, created_at desc);
create index enquiries_student_idx on public.enquiries (student_id, created_at desc);
create index enquiries_property_idx on public.enquiries (property_id, created_at desc);

create table public.property_visits (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid references public.profiles(id) on delete set null,
  visit_date date not null,
  time_slot text not null check (time_slot in ('09-11', '11-13', '13-15', '15-17', '17-19')),
  name text not null check (char_length(name) between 1 and 80),
  phone text not null check (phone ~ '^\+?[0-9]{10,13}$'),
  message text check (char_length(message) <= 1000),
  status public.visit_status not null default 'requested',
  owner_note text check (char_length(owner_note) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index property_visits_student_idx on public.property_visits (student_id, visit_date desc);
create index property_visits_owner_idx on public.property_visits (owner_id, visit_date desc);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  room_type_id uuid references public.room_types(id) on delete set null,
  student_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid references public.profiles(id) on delete set null,
  move_in_date date not null,
  duration_months int not null check (duration_months between 1 and 36),
  rent int not null default 0,        -- copied from the room type by the server, never from the client
  deposit int not null default 0,
  name text not null check (char_length(name) between 1 and 80),
  phone text not null check (phone ~ '^\+?[0-9]{10,13}$'),
  message text check (char_length(message) <= 1000),
  status public.booking_status not null default 'pending',
  owner_note text check (char_length(owner_note) <= 1000),
  suggested_room_type_id uuid references public.room_types(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index bookings_student_idx on public.bookings (student_id, created_at desc);
create index bookings_owner_idx on public.bookings (owner_id, created_at desc);
create index bookings_property_idx on public.bookings (property_id);

create table public.booking_status_history (
  id bigint generated always as identity primary key,
  booking_id uuid not null references public.bookings(id) on delete cascade,
  from_status public.booking_status,
  to_status public.booking_status not null,
  changed_by uuid references public.profiles(id) on delete set null,
  note text,
  created_at timestamptz not null default now()
);
create index booking_status_history_booking_idx on public.booking_status_history (booking_id, created_at);

-- Written only by a server-side payment integration (none configured yet)
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete cascade,
  kind text not null check (kind in ('rent', 'deposit', 'other')),
  amount int not null check (amount > 0),
  currency text not null default 'INR',
  provider text,
  provider_ref text,
  status text not null default 'created' check (status in ('created', 'paid', 'failed', 'refunded')),
  receipt_no text unique,
  created_at timestamptz not null default now()
);
create index payments_booking_idx on public.payments (booking_id);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  comment text check (char_length(comment) <= 1500),
  status text not null default 'published' check (status in ('published', 'hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (property_id, user_id)
);
create index reviews_property_idx on public.reviews (property_id, created_at desc);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.profiles(id) on delete set null,
  property_id uuid references public.properties(id) on delete cascade,
  reported_user_id uuid references public.profiles(id) on delete cascade,
  reason text not null check (reason in ('fake_listing', 'wrong_info', 'already_rented', 'asked_advance_payment', 'misbehaviour', 'duplicate', 'safety', 'other')),
  details text check (char_length(details) <= 2000),
  status public.report_status not null default 'open',
  admin_note text,
  resolved_by uuid references public.profiles(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  check (property_id is not null or reported_user_id is not null)
);
create index reports_status_idx on public.reports (status, created_at desc);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null,
  title text not null,
  body text,
  link text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

create table public.admin_activity_logs (
  id bigint generated always as identity primary key,
  admin_id uuid references public.profiles(id) on delete set null,
  action text not null,
  entity text not null,
  entity_id text,
  details jsonb,
  created_at timestamptz not null default now()
);
create index admin_activity_logs_created_idx on public.admin_activity_logs (created_at desc);

-- ---------- Platform ----------
create table public.app_settings (
  key text primary key,
  value jsonb not null,
  is_public boolean not null default true,
  updated_at timestamptz not null default now()
);

create table public.content_pages (
  slug text primary key,            -- 'privacy', 'terms', 'help', 'safety', 'booking-terms'
  title text not null,
  title_hi text,
  body text not null default '',
  body_hi text,
  updated_at timestamptz not null default now()
);

-- Future-ready roommate finder. Only coarse preferences; no phone numbers.
create table public.roommate_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  budget_max int check (budget_max between 0 and 100000),
  location_id bigint references public.locations(id) on delete set null,
  study_schedule text check (study_schedule in ('early_bird', 'night_owl', 'flexible')),
  sharing_pref public.sharing_type,
  food_pref text check (food_pref in ('veg', 'non_veg', 'any')),
  gender text check (gender in ('male', 'female', 'other')),
  about text check (char_length(about) <= 300),
  is_visible boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
