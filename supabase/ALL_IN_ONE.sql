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
-- =====================================================================
-- Helpers, triggers and business rules
-- =====================================================================

-- ---------- Role helpers ----------
create or replace function public.has_role(r public.app_role)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.user_roles where user_id = auth.uid() and role = r)
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select public.has_role('admin')
$$;

create or replace function public.is_blocked()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select is_blocked from public.profiles where id = auth.uid()), false)
$$;

-- Functions below set app.trusted = 'on' to pass the column guards.
create or replace function public.is_trusted()
returns boolean language sql stable as $$
  select coalesce(current_setting('app.trusted', true), '') = 'on' or public.is_admin()
$$;

create or replace function public.km_between(lat1 double precision, lng1 double precision, lat2 double precision, lng2 double precision)
returns double precision language sql immutable as $$
  select case when lat1 is null or lat2 is null then null else
    2 * 6371 * asin(sqrt(
      power(sin(radians(lat2 - lat1) / 2), 2) +
      cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)))
  end
$$;

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;

do $$ declare t text; begin
  foreach t in array array['profiles','owner_profiles','properties','room_types','property_visits','bookings','reviews','roommate_profiles','property_contacts']
  loop execute format('create trigger %I_touch before update on public.%I for each row execute function public.touch_updated_at()', t, t);
  end loop;
end $$;

-- ---------- Notifications ----------
create or replace function public.notify(p_user uuid, p_type text, p_title text, p_body text, p_link text)
returns void language sql security definer set search_path = public as $$
  insert into public.notifications (user_id, type, title, body, link)
  select p_user, p_type, p_title, p_body, p_link where p_user is not null
$$;

create or replace function public.notify_admins(p_type text, p_title text, p_body text, p_link text)
returns void language sql security definer set search_path = public as $$
  insert into public.notifications (user_id, type, title, body, link)
  select user_id, p_type, p_title, p_body, p_link from public.user_roles where role = 'admin'
$$;

create or replace function public.log_admin(p_action text, p_entity text, p_entity_id text, p_details jsonb default null)
returns void language sql security definer set search_path = public as $$
  insert into public.admin_activity_logs (admin_id, action, entity, entity_id, details)
  values (auth.uid(), p_action, p_entity, p_entity_id, p_details)
$$;

-- ---------- New users ----------
-- Role comes from sign-up metadata, and can only be student or owner.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_role public.app_role := case when new.raw_user_meta_data->>'role' = 'owner' then 'owner' else 'student' end;
begin
  insert into public.profiles (id, email, phone, full_name)
  values (new.id, new.email, nullif(new.phone, ''), left(nullif(new.raw_user_meta_data->>'full_name', ''), 80))
  on conflict (id) do nothing;
  insert into public.user_roles (user_id, role) values (new.id, v_role) on conflict do nothing;
  if v_role = 'owner' then
    insert into public.owner_profiles (user_id) values (new.id) on conflict do nothing;
  end if;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Users cannot unblock themselves.
create or replace function public.guard_profile()
returns trigger language plpgsql as $$
begin
  if not public.is_trusted() then
    new.is_blocked := old.is_blocked;
    new.id := old.id;
  end if;
  return new;
end $$;
create trigger profiles_guard before update on public.profiles for each row execute function public.guard_profile();

create or replace function public.guard_owner_profile()
returns trigger language plpgsql as $$
begin
  if not public.is_trusted() then
    new.verification_status := old.verification_status;
    new.verified_at := old.verified_at;
    new.verified_by := old.verified_by;
    new.verification_note := old.verification_note;
  end if;
  return new;
end $$;
create trigger owner_profiles_guard before update on public.owner_profiles for each row execute function public.guard_owner_profile();

-- ---------- Property column guards ----------
create or replace function public.guard_property()
returns trigger language plpgsql as $$
begin
  if public.is_trusted() then return new; end if;

  if tg_op = 'INSERT' then
    new.owner_id := auth.uid();
    new.status := 'draft';
    new.is_verified := false; new.verified_at := null;
    new.is_featured := false; new.featured_until := null;
    new.views_count := 0; new.contact_clicks := 0;
    new.is_demo := false; new.published_at := null; new.possible_duplicate_of := null;
    new.total_beds := 0; new.available_beds := 0; new.rent_min := 0; new.rent_max := 0;
    return new;
  end if;

  -- UPDATE by the owner
  new.owner_id := old.owner_id;
  new.is_verified := old.is_verified; new.verified_at := old.verified_at;
  new.is_featured := old.is_featured; new.featured_until := old.featured_until;
  new.views_count := old.views_count; new.contact_clicks := old.contact_clicks;
  new.is_demo := old.is_demo; new.published_at := old.published_at;
  new.possible_duplicate_of := old.possible_duplicate_of;
  new.total_beds := old.total_beds; new.available_beds := old.available_beds;
  new.rent_min := old.rent_min; new.rent_max := old.rent_max;
  new.status_note := old.status_note;

  -- Owners may only pause and resume a live listing.
  if new.status is distinct from old.status then
    if not ((old.status = 'approved' and new.status = 'paused')
         or (old.status = 'paused' and new.status = 'approved' and old.published_at is not null)) then
      new.status := old.status;
    end if;
  end if;

  -- Changing what the listing IS sends it back for review and removes the badge.
  if old.status in ('approved', 'paused') and (
       new.name is distinct from old.name or new.address is distinct from old.address
    or new.category is distinct from old.category or new.lat is distinct from old.lat
    or new.lng is distinct from old.lng or new.gender is distinct from old.gender) then
    new.status := 'pending';
    new.is_verified := false; new.verified_at := null;
  end if;
  return new;
end $$;
create trigger properties_guard before insert or update on public.properties
  for each row execute function public.guard_property();

-- ---------- Duplicate detection ----------
create or replace function public.flag_duplicates()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
begin
  if tg_op = 'INSERT' or new.name is distinct from old.name or new.lat is distinct from old.lat or new.lng is distinct from old.lng then
    select p.id into new.possible_duplicate_of
    from public.properties p
    where p.id <> new.id and p.status not in ('rejected', 'suspended')
      and similarity(lower(p.name), lower(new.name)) > 0.55
      and (public.km_between(p.lat, p.lng, new.lat, new.lng) < 0.25
           or lower(coalesce(p.address, '')) = lower(coalesce(new.address, '-')))
    order by similarity(lower(p.name), lower(new.name)) desc
    limit 1;
  end if;
  return new;
end $$;
create trigger properties_duplicates before insert or update on public.properties
  for each row execute function public.flag_duplicates();

-- ---------- Rooms keep the listing's rent and beds in sync ----------
create or replace function public.sync_property_rooms()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_pid uuid := coalesce(new.property_id, old.property_id);
        v_prev text := coalesce(current_setting('app.trusted', true), '');
begin
  perform set_config('app.trusted', 'on', true);
  update public.properties p set
    rent_min = coalesce((select min(rent) from public.room_types where property_id = v_pid and is_available), 0),
    rent_max = coalesce((select max(rent) from public.room_types where property_id = v_pid and is_available), 0),
    total_beds = coalesce((select sum(total_beds) from public.room_types where property_id = v_pid), 0),
    available_beds = coalesce((select sum(available_beds) from public.room_types where property_id = v_pid and is_available), 0)
  where p.id = v_pid;
  perform set_config('app.trusted', v_prev, true);
  return null;
end $$;
create trigger room_types_sync after insert or update or delete on public.room_types
  for each row execute function public.sync_property_rooms();

-- ---------- Availability history and alerts ----------
create or replace function public.on_availability_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.available_beds is distinct from old.available_beds then
    insert into public.property_availability (property_id, available_beds_before, available_beds_after, changed_by)
    values (new.id, old.available_beds, new.available_beds, auth.uid());
    if new.status = 'approved' and old.available_beds = 0 and new.available_beds > 0 then
      insert into public.notifications (user_id, type, title, body, link)
      select f.user_id, 'availability', 'Beds available again', new.name || ' now has ' || new.available_beds || ' bed(s) free.', '/property/' || new.id
      from public.favourites f where f.property_id = new.id;
    elsif new.status = 'approved' and old.available_beds > 0 and new.available_beds = 0 then
      insert into public.notifications (user_id, type, title, body, link)
      select f.user_id, 'availability', 'Now full', new.name || ' has no free beds right now.', '/property/' || new.id
      from public.favourites f where f.property_id = new.id;
    end if;
  end if;
  return null;
end $$;
create trigger properties_availability after update of available_beds on public.properties
  for each row execute function public.on_availability_change();

-- ---------- Saved-search alerts when a listing goes live ----------
create or replace function public.on_property_published()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'approved' and old.status is distinct from 'approved' and old.published_at is null then
    insert into public.notifications (user_id, type, title, body, link)
    select s.user_id, 'saved_search', 'New match: ' || new.name,
           'A new listing matches your saved search "' || s.name || '".', '/property/' || new.id
    from public.saved_searches s
    where s.notify
      and (s.params->>'category' is null or s.params->>'category' = new.category::text)
      and (s.params->>'gender' is null or s.params->>'gender' in (new.gender::text, 'any') or new.gender = 'any')
      and (s.params->>'rentMax' is null or new.rent_min <= (s.params->>'rentMax')::int)
      and (s.params->>'locationId' is null or (s.params->>'locationId')::bigint = new.location_id)
      and s.user_id is distinct from new.owner_id;
  end if;
  return null;
end $$;
create trigger properties_published after update of status on public.properties
  for each row execute function public.on_property_published();

-- ---------- Visits ----------
create or replace function public.before_visit_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare p public.properties;
begin
  select * into p from public.properties where id = new.property_id;
  if p.id is null or p.status <> 'approved' then raise exception 'This property is not available for visits'; end if;
  if new.visit_date < current_date or new.visit_date > current_date + 60 then
    raise exception 'Pick a visit date within the next 60 days';
  end if;
  if not public.is_trusted() then new.student_id := auth.uid(); end if;
  if new.student_id = p.owner_id then raise exception 'You cannot book a visit to your own property'; end if;
  if exists (select 1 from public.property_visits v where v.student_id = new.student_id and v.property_id = new.property_id
             and v.status in ('requested', 'accepted') and v.visit_date >= current_date) then
    raise exception 'You already have an upcoming visit for this property';
  end if;
  new.owner_id := p.owner_id;
  new.status := 'requested';
  new.owner_note := null;
  return new;
end $$;
create trigger property_visits_before_insert before insert on public.property_visits
  for each row execute function public.before_visit_insert();

create or replace function public.after_visit_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public.notify(new.owner_id, 'visit', 'New visit request',
    new.name || ' wants to visit on ' || to_char(new.visit_date, 'DD Mon') || ' (' || new.time_slot || ').', '/owner/enquiries');
  return null;
end $$;
create trigger property_visits_after_insert after insert on public.property_visits
  for each row execute function public.after_visit_insert();

-- ---------- Bookings ----------
create or replace function public.before_booking_insert()
returns trigger language plpgsql security definer set search_path = public as $$
declare p public.properties; r public.room_types;
begin
  select * into p from public.properties where id = new.property_id;
  if p.id is null or p.status <> 'approved' then raise exception 'This property is not taking bookings'; end if;
  select * into r from public.room_types where id = new.room_type_id and property_id = new.property_id;
  if r.id is null then raise exception 'Choose a room type of this property'; end if;
  if not r.is_available or r.available_beds < 1 then raise exception 'This room type is full'; end if;
  if new.move_in_date < current_date then raise exception 'Move-in date cannot be in the past'; end if;
  if not public.is_trusted() then new.student_id := auth.uid(); end if;
  if new.student_id = p.owner_id then raise exception 'You cannot book your own property'; end if;
  if exists (select 1 from public.bookings b where b.student_id = new.student_id and b.property_id = new.property_id
             and b.status in ('pending', 'accepted', 'visit_scheduled')) then
    raise exception 'You already have an open booking request for this property';
  end if;
  new.owner_id := p.owner_id;
  new.rent := r.rent;
  new.deposit := greatest(r.deposit, 0);
  new.status := 'pending';
  new.owner_note := null;
  new.suggested_room_type_id := null;
  return new;
end $$;
create trigger bookings_before_insert before insert on public.bookings
  for each row execute function public.before_booking_insert();

create or replace function public.after_booking_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.booking_status_history (booking_id, from_status, to_status, changed_by)
  values (new.id, null, 'pending', new.student_id);
  perform public.notify(new.owner_id, 'booking', 'New booking request',
    new.name || ' requested a bed from ' || to_char(new.move_in_date, 'DD Mon') || '.', '/owner/bookings');
  return null;
end $$;
create trigger bookings_after_insert after insert on public.bookings
  for each row execute function public.after_booking_insert();

-- ---------- Reviews: only people who visited or stayed ----------
create or replace function public.before_review_write()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if public.is_trusted() then return new; end if;
  new.user_id := auth.uid();
  if tg_op = 'INSERT' then new.status := 'published'; else new.status := old.status; end if;
  if not exists (select 1 from public.bookings b where b.student_id = new.user_id and b.property_id = new.property_id and b.status in ('confirmed', 'completed'))
     and not exists (select 1 from public.property_visits v where v.student_id = new.user_id and v.property_id = new.property_id and v.status = 'completed') then
    raise exception 'You can review a property after you visit or stay there';
  end if;
  return new;
end $$;
create trigger reviews_before_write before insert or update on public.reviews
  for each row execute function public.before_review_write();

-- ---------- Reports ----------
create or replace function public.before_report_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not public.is_trusted() then
    new.reporter_id := auth.uid();
    new.status := 'open'; new.admin_note := null; new.resolved_by := null; new.resolved_at := null;
  end if;
  if (select count(*) from public.reports where reporter_id = new.reporter_id and created_at > now() - interval '1 day') >= 10 then
    raise exception 'Too many reports today. Please try again tomorrow.';
  end if;
  return new;
end $$;
create trigger reports_before_insert before insert on public.reports
  for each row execute function public.before_report_insert();

create or replace function public.after_report_insert()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform public.notify_admins('report', 'New report: ' || replace(new.reason, '_', ' '), left(coalesce(new.details, ''), 140), '/admin/reports');
  return null;
end $$;
create trigger reports_after_insert after insert on public.reports
  for each row execute function public.after_report_insert();
-- =====================================================================
-- API: functions the app calls with supabase.rpc(...)
-- Every function checks who is calling. Errors are plain sentences the
-- app can show.
-- =====================================================================

create or replace function public._require_user()
returns uuid language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Please log in first'; end if;
  if public.is_blocked() then raise exception 'Your account is blocked. Contact support.'; end if;
  return auth.uid();
end $$;

create or replace function public._require_admin()
returns uuid language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'Admins only'; end if;
  return auth.uid();
end $$;

create or replace function public._trust()
returns void language sql as $$ select set_config('app.trusted', 'on', true) $$;

-- ---------------------------------------------------------------------
-- SEARCH (database-backed; public sees approved listings only)
-- p: { q, category[], gender, sharing[], rentMin, rentMax, amenities[],
--      furnishing[], bhk, depositMax, availableNow, verifiedOnly, food,
--      coachingId, locationId, maxKm, term, featuredOnly, ids[],
--      sort: recommended|price_asc|price_desc|recent|popular|distance,
--      limit, offset }
-- ---------------------------------------------------------------------
create or replace function public.search_properties(p jsonb default '{}'::jsonb)
returns table (
  id uuid, name text, category public.property_category, gender public.gender_pref,
  furnishing public.furnishing, rent_min int, rent_max int, deposit int,
  available_beds int, total_beds int, is_verified boolean, is_featured boolean, is_demo boolean,
  food_included boolean, location_id bigint, location_name text, address text, lat double precision, lng double precision,
  distance_km double precision, cover_path text, amenity_ids text[], sharing_types text[],
  rating_avg numeric, rating_count int, created_at timestamptz, total_count bigint
)
language plpgsql stable security definer set search_path = public, extensions as $$
declare
  v_q text := nullif(trim(p->>'q'), '');
  v_olat double precision; v_olng double precision;
  v_limit int := least(coalesce((p->>'limit')::int, 20), 60);
  v_offset int := greatest(coalesce((p->>'offset')::int, 0), 0);
  v_sort text := coalesce(p->>'sort', 'recommended');
begin
  if (p->>'coachingId') is not null then
    select c.lat, c.lng into v_olat, v_olng from public.coaching_centres c where c.id = (p->>'coachingId')::bigint;
  elsif (p->>'locationId') is not null and (p->>'maxKm') is not null then
    select l.lat, l.lng into v_olat, v_olng from public.locations l where l.id = (p->>'locationId')::bigint;
  elsif (p->>'lat') is not null then
    v_olat := (p->>'lat')::double precision; v_olng := (p->>'lng')::double precision;
  end if;

  return query
  with base as (
    select pr.*, l.name as loc_name,
           public.km_between(v_olat, v_olng, pr.lat, pr.lng) as dist
    from public.properties pr
    left join public.locations l on l.id = pr.location_id
    where pr.status = 'approved'
      and (p->'ids' is null or pr.id::text in (select jsonb_array_elements_text(p->'ids')))
      and (v_q is null
           or pr.search @@ plainto_tsquery('simple', v_q)
           or pr.name ilike '%' || v_q || '%'
           or similarity(pr.name, v_q) > 0.3
           or l.name ilike '%' || v_q || '%'
           or pr.address ilike '%' || v_q || '%')
      and (p->'category' is null or jsonb_array_length(p->'category') = 0 or pr.category::text in (select jsonb_array_elements_text(p->'category')))
      and (p->>'gender' is null or p->>'gender' = 'any' or pr.gender::text = p->>'gender' or pr.gender = 'any')
      and (p->>'rentMin' is null or pr.rent_max >= (p->>'rentMin')::int)
      and (p->>'rentMax' is null or pr.rent_min <= (p->>'rentMax')::int)
      and (p->>'depositMax' is null or pr.deposit <= (p->>'depositMax')::int)
      and (coalesce((p->>'availableNow')::boolean, false) = false or (pr.available_beds > 0 and (pr.available_from is null or pr.available_from <= current_date)))
      and (coalesce((p->>'verifiedOnly')::boolean, false) = false or pr.is_verified)
      and (coalesce((p->>'featuredOnly')::boolean, false) = false or (pr.is_featured and (pr.featured_until is null or pr.featured_until > now())))
      and (coalesce((p->>'food')::boolean, false) = false or pr.food_included)
      and (p->>'locationId' is null or (p->>'maxKm') is not null or pr.location_id = (p->>'locationId')::bigint)
      and (p->'furnishing' is null or jsonb_array_length(p->'furnishing') = 0 or pr.furnishing::text in (select jsonb_array_elements_text(p->'furnishing')))
      and (p->>'bhk' is null or pr.bhk = (p->>'bhk')::int)
      and (p->>'term' is null or pr.rental_term::text = p->>'term' or pr.rental_term = 'both')
      and (p->'sharing' is null or jsonb_array_length(p->'sharing') = 0 or exists (
            select 1 from public.room_types r where r.property_id = pr.id and r.is_available
              and r.sharing::text in (select jsonb_array_elements_text(p->'sharing'))))
      and (p->'amenities' is null or jsonb_array_length(p->'amenities') = 0 or (
            select count(*) from public.property_amenities a where a.property_id = pr.id
              and a.amenity_id in (select jsonb_array_elements_text(p->'amenities'))) = jsonb_array_length(p->'amenities'))
  ),
  filtered as (
    select * from base b where (p->>'maxKm') is null or b.dist is null or b.dist <= (p->>'maxKm')::double precision
  )
  select f.id, f.name, f.category, f.gender, f.furnishing, f.rent_min, f.rent_max, f.deposit,
         f.available_beds, f.total_beds, f.is_verified,
         (f.is_featured and (f.featured_until is null or f.featured_until > now())) as is_featured,
         f.is_demo, f.food_included, f.location_id, f.loc_name, f.address, f.lat, f.lng,
         round(f.dist::numeric, 2)::double precision,
         (select i.path from public.property_images i where i.property_id = f.id order by i.is_cover desc, i.sort limit 1),
         coalesce((select array_agg(a.amenity_id order by a.amenity_id) from public.property_amenities a where a.property_id = f.id), '{}'),
         coalesce((select array_agg(distinct r.sharing::text) from public.room_types r where r.property_id = f.id and r.is_available), '{}'),
         (select round(avg(rv.rating)::numeric, 1) from public.reviews rv where rv.property_id = f.id and rv.status = 'published'),
         (select count(*)::int from public.reviews rv where rv.property_id = f.id and rv.status = 'published'),
         f.created_at,
         count(*) over ()
  from filtered f
  order by
    case when v_sort = 'price_asc' then f.rent_min end asc nulls last,
    case when v_sort = 'price_desc' then f.rent_min end desc nulls last,
    case when v_sort = 'recent' then f.published_at end desc nulls last,
    case when v_sort = 'popular' then f.views_count + 5 * f.contact_clicks end desc nulls last,
    case when v_sort = 'distance' then f.dist end asc nulls last,
    (f.available_beds > 0) desc,
    (f.is_featured and (f.featured_until is null or f.featured_until > now())) desc,
    f.is_verified desc,
    f.views_count + 5 * f.contact_clicks desc,
    f.created_at desc
  limit v_limit offset v_offset;
end $$;

-- Distances from a listing to every coaching centre (for the details page)
create or replace function public.nearby_coaching(p_property uuid)
returns table (id bigint, name text, distance_km double precision)
language sql stable security definer set search_path = public as $$
  select c.id, c.name, round(public.km_between(pr.lat, pr.lng, c.lat, c.lng)::numeric, 2)::double precision
  from public.properties pr cross join public.coaching_centres c
  where pr.id = p_property and c.is_active and pr.lat is not null and c.lat is not null
    and (pr.status = 'approved' or pr.owner_id = auth.uid() or public.is_admin())
  order by 3 limit 6
$$;

create or replace function public.record_view(p_property uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._trust();
  update public.properties set views_count = views_count + 1
  where id = p_property and status = 'approved' and owner_id is distinct from auth.uid();
end $$;

-- ---------------------------------------------------------------------
-- CONTACT: numbers are only returned here, to a logged-in user, and
-- every reveal is logged as an enquiry for the owner.
-- ---------------------------------------------------------------------
create or replace function public.reveal_contact(p_property uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user(); pr public.properties; c public.property_contacts; v_first boolean;
begin
  select * into pr from public.properties where id = p_property;
  if pr.id is null or pr.status <> 'approved' then raise exception 'This listing is not available'; end if;
  if pr.contact_visibility = 'hidden' and pr.owner_id is distinct from v_uid then
    raise exception 'The owner has chosen to be contacted through visit or booking requests only';
  end if;
  if (select count(*) from public.enquiries e where e.student_id = v_uid and e.type = 'contact_reveal'
      and e.created_at > now() - interval '1 day') >= 40 then
    raise exception 'Daily limit reached for viewing contact numbers. Try again tomorrow.';
  end if;
  select * into c from public.property_contacts where property_id = p_property;
  if c.property_id is null then raise exception 'The owner has not added a contact number yet'; end if;

  v_first := not exists (select 1 from public.enquiries e where e.student_id = v_uid and e.property_id = p_property
                         and e.type = 'contact_reveal' and e.created_at > now() - interval '1 day');
  if v_first and pr.owner_id is distinct from v_uid then
    insert into public.enquiries (property_id, student_id, owner_id, type) values (p_property, v_uid, pr.owner_id, 'contact_reveal');
    perform public._trust();
    update public.properties set contact_clicks = contact_clicks + 1 where id = p_property;
    perform public.notify(pr.owner_id, 'enquiry', 'Someone viewed your number',
      'A student viewed the contact number for ' || pr.name || '.', '/owner/enquiries');
  end if;
  return jsonb_build_object('name', pr.contact_name, 'phone', c.phone, 'whatsapp', coalesce(c.whatsapp, c.phone),
    'alternate', c.alternate, 'preferred', pr.preferred_contact, 'isDemo', c.is_demo);
end $$;

create or replace function public.log_contact_click(p_property uuid, p_type public.enquiry_type)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user(); v_owner uuid;
begin
  if p_type not in ('call_click', 'whatsapp_click') then raise exception 'Unknown contact type'; end if;
  select owner_id into v_owner from public.properties where id = p_property and status = 'approved';
  if not exists (select 1 from public.properties where id = p_property and status = 'approved') then return; end if;
  insert into public.enquiries (property_id, student_id, owner_id, type) values (p_property, v_uid, v_owner, p_type);
end $$;

create or replace function public.send_enquiry(p_property uuid, p_message text)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user(); pr public.properties;
begin
  if char_length(trim(coalesce(p_message, ''))) < 2 then raise exception 'Write a short message'; end if;
  select * into pr from public.properties where id = p_property and status = 'approved';
  if pr.id is null then raise exception 'This listing is not available'; end if;
  if (select count(*) from public.enquiries where student_id = v_uid and type = 'message' and created_at > now() - interval '1 hour') >= 15 then
    raise exception 'Too many messages. Please wait a little.';
  end if;
  insert into public.enquiries (property_id, student_id, owner_id, type, message) values (p_property, v_uid, pr.owner_id, 'message', left(p_message, 1000));
  perform public.notify(pr.owner_id, 'enquiry', 'New message about ' || pr.name, left(p_message, 140), '/owner/enquiries');
end $$;

-- ---------------------------------------------------------------------
-- VISITS
-- ---------------------------------------------------------------------
create or replace function public.visit_action(p_visit uuid, p_action text, p_note text default null)
returns public.property_visits language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user(); v public.property_visits; v_name text;
begin
  select * into v from public.property_visits where id = p_visit for update;
  if v.id is null then raise exception 'Visit not found'; end if;
  select name into v_name from public.properties where id = v.property_id;

  if v_uid = v.owner_id or public.is_admin() then
    if p_action = 'accept' and v.status = 'requested' then v.status := 'accepted';
    elsif p_action = 'reject' and v.status in ('requested', 'accepted') then v.status := 'rejected';
    elsif p_action = 'complete' and v.status = 'accepted' then v.status := 'completed';
    else raise exception 'This action is not possible now'; end if;
    perform public.notify(v.student_id, 'visit', 'Visit ' || v.status::text,
      'Your visit to ' || v_name || ' on ' || to_char(v.visit_date, 'DD Mon') || ' was ' || v.status::text || coalesce('. Note: ' || p_note, '.'), '/bookings');
  elsif v_uid = v.student_id then
    if p_action = 'cancel' and v.status in ('requested', 'accepted') then v.status := 'cancelled';
    else raise exception 'This action is not possible now'; end if;
    perform public.notify(v.owner_id, 'visit', 'Visit cancelled', v.name || ' cancelled the visit on ' || to_char(v.visit_date, 'DD Mon') || '.', '/owner/enquiries');
  else
    raise exception 'Not allowed';
  end if;

  update public.property_visits set status = v.status, owner_note = coalesce(left(p_note, 1000), owner_note)
  where id = p_visit returning * into v;
  return v;
end $$;

-- ---------------------------------------------------------------------
-- BOOKINGS
--  owner:   accept | reject | schedule_visit | suggest_room | mark_unavailable | complete
--  student: confirm | cancel | accept_suggestion
-- A request is never confirmed until the owner accepts AND the student confirms.
-- ---------------------------------------------------------------------
create or replace function public.booking_action(p_booking uuid, p_action text, p_note text default null, p_room uuid default null)
returns public.bookings language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := public._require_user();
  b public.bookings; v_from public.booking_status; v_name text; r public.room_types;
  v_owner_side boolean; v_notify uuid; v_msg text;
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null then raise exception 'Booking not found'; end if;
  v_from := b.status;
  select name into v_name from public.properties where id = b.property_id;
  v_owner_side := (v_uid = b.owner_id) or public.is_admin();
  perform public._trust();

  if v_owner_side and p_action = 'accept' and b.status in ('pending', 'visit_scheduled') then
    b.status := 'accepted';
  elsif v_owner_side and p_action = 'reject' and b.status in ('pending', 'visit_scheduled', 'accepted') then
    b.status := 'rejected';
  elsif v_owner_side and p_action = 'schedule_visit' and b.status = 'pending' then
    b.status := 'visit_scheduled';
  elsif v_owner_side and p_action = 'suggest_room' and b.status in ('pending', 'visit_scheduled') then
    select * into r from public.room_types where id = p_room and property_id = b.property_id and is_available and available_beds > 0;
    if r.id is null then raise exception 'Choose an available room type of this property'; end if;
    b.suggested_room_type_id := r.id;
  elsif v_owner_side and p_action = 'mark_unavailable' and b.status in ('pending', 'visit_scheduled', 'accepted') then
    b.status := 'rejected';
    update public.room_types set available_beds = 0 where id = b.room_type_id;
    p_note := coalesce(p_note, 'This room type is no longer available');
  elsif v_owner_side and p_action = 'complete' and b.status = 'confirmed' then
    b.status := 'completed';
  elsif v_uid = b.student_id and p_action = 'confirm' and b.status = 'accepted' then
    update public.room_types set available_beds = available_beds - 1
    where id = b.room_type_id and available_beds > 0 returning * into r;
    if r.id is null then raise exception 'Sorry, this room type just became full. Contact the owner.'; end if;
    b.status := 'confirmed';
  elsif v_uid = b.student_id and p_action = 'cancel' and b.status in ('pending', 'accepted', 'visit_scheduled', 'confirmed') then
    if b.status = 'confirmed' then
      update public.room_types set available_beds = least(available_beds + 1, total_beds) where id = b.room_type_id;
    end if;
    b.status := 'cancelled';
  elsif v_uid = b.student_id and p_action = 'accept_suggestion' and b.suggested_room_type_id is not null and b.status in ('pending', 'visit_scheduled') then
    select * into r from public.room_types where id = b.suggested_room_type_id and is_available and available_beds > 0;
    if r.id is null then raise exception 'The suggested room is no longer available'; end if;
    b.room_type_id := r.id; b.rent := r.rent; b.deposit := r.deposit; b.suggested_room_type_id := null;
    b.status := 'accepted';
  else
    raise exception 'This action is not possible now';
  end if;

  update public.bookings set status = b.status, room_type_id = b.room_type_id, rent = b.rent, deposit = b.deposit,
    suggested_room_type_id = b.suggested_room_type_id, owner_note = case when v_owner_side then coalesce(left(p_note, 1000), owner_note) else owner_note end
  where id = p_booking returning * into b;

  insert into public.booking_status_history (booking_id, from_status, to_status, changed_by, note)
  values (b.id, v_from, b.status, v_uid, coalesce(left(p_note, 1000), case when p_action = 'suggest_room' then 'Owner suggested another room' end));

  v_notify := case when v_owner_side then b.student_id else b.owner_id end;
  v_msg := case p_action
    when 'accept' then 'Your booking request for ' || v_name || ' was accepted. Confirm it to reserve your bed.'
    when 'reject' then 'Your booking request for ' || v_name || ' was not accepted.'
    when 'mark_unavailable' then 'The room you requested at ' || v_name || ' is no longer available.'
    when 'schedule_visit' then 'The owner of ' || v_name || ' wants you to visit first.'
    when 'suggest_room' then 'The owner of ' || v_name || ' suggested a different room for you.'
    when 'complete' then 'Your stay at ' || v_name || ' is marked completed. You can now leave a review.'
    when 'confirm' then b.name || ' confirmed the booking at ' || v_name || '.'
    when 'cancel' then b.name || ' cancelled the booking at ' || v_name || '.'
    when 'accept_suggestion' then b.name || ' accepted your suggested room at ' || v_name || '.'
  end;
  perform public.notify(v_notify, 'booking', 'Booking update', v_msg || coalesce(' Note: ' || p_note, ''),
    case when v_owner_side then '/bookings' else '/owner/bookings' end);
  return b;
end $$;

-- ---------------------------------------------------------------------
-- OWNERS
-- ---------------------------------------------------------------------
create or replace function public.become_owner()
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user();
begin
  insert into public.user_roles (user_id, role) values (v_uid, 'owner') on conflict do nothing;
  insert into public.owner_profiles (user_id) values (v_uid) on conflict do nothing;
end $$;

create or replace function public.submit_owner_verification(p_id_type text, p_id_doc_path text, p_property_doc_path text default null)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user();
begin
  if not public.has_role('owner') then raise exception 'Register as an owner first'; end if;
  if p_id_doc_path is null or split_part(p_id_doc_path, '/', 1) <> v_uid::text then raise exception 'Upload your ID document first'; end if;
  perform public._trust();
  update public.owner_profiles set id_type = p_id_type, id_doc_path = p_id_doc_path, property_doc_path = p_property_doc_path,
    verification_status = 'pending', verification_note = null
  where user_id = v_uid and verification_status <> 'verified';
  perform public.notify_admins('owner_verification', 'Owner verification request',
    coalesce((select full_name from public.profiles where id = v_uid), 'An owner') || ' submitted documents.', '/admin/owners');
end $$;

create or replace function public.submit_property(p_property uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user(); pr public.properties; v_missing text[] := '{}';
begin
  select * into pr from public.properties where id = p_property;
  if pr.id is null or pr.owner_id <> v_uid then raise exception 'Listing not found'; end if;
  if pr.status not in ('draft', 'rejected') then raise exception 'This listing is already submitted'; end if;
  if coalesce(pr.address, '') = '' then v_missing := array_append(v_missing, 'address'); end if;
  if pr.location_id is null then v_missing := array_append(v_missing, 'locality'); end if;
  if not exists (select 1 from public.room_types where property_id = p_property) then v_missing := array_append(v_missing, 'room types and rent'); end if;
  if not exists (select 1 from public.property_images where property_id = p_property) then v_missing := array_append(v_missing, 'at least one photo'); end if;
  if not exists (select 1 from public.property_contacts where property_id = p_property) then v_missing := array_append(v_missing, 'contact number'); end if;
  if array_length(v_missing, 1) > 0 then raise exception 'Please add: %', array_to_string(v_missing, ', '); end if;
  perform public._trust();
  update public.properties set status = 'pending', status_note = null where id = p_property;
  perform public.notify_admins('listing', 'Listing waiting for approval', pr.name, '/admin/properties?status=pending');
end $$;

create or replace function public.mark_property_full(p_property uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := public._require_user();
begin
  if not exists (select 1 from public.properties where id = p_property and (owner_id = v_uid or public.is_admin())) then
    raise exception 'Listing not found';
  end if;
  update public.room_types set available_beds = 0 where property_id = p_property;
end $$;

create or replace function public.owner_dashboard()
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'activeProperties', (select count(*) from public.properties where owner_id = auth.uid() and status = 'approved'),
    'totalProperties', (select count(*) from public.properties where owner_id = auth.uid()),
    'pendingApproval', (select count(*) from public.properties where owner_id = auth.uid() and status = 'pending'),
    'views', (select coalesce(sum(views_count), 0) from public.properties where owner_id = auth.uid()),
    'contactClicks', (select coalesce(sum(contact_clicks), 0) from public.properties where owner_id = auth.uid()),
    'enquiries', (select count(*) from public.enquiries where owner_id = auth.uid()),
    'enquiries7d', (select count(*) from public.enquiries where owner_id = auth.uid() and created_at > now() - interval '7 days'),
    'pendingBookings', (select count(*) from public.bookings where owner_id = auth.uid() and status in ('pending', 'visit_scheduled')),
    'confirmedBookings', (select count(*) from public.bookings where owner_id = auth.uid() and status = 'confirmed'),
    'upcomingVisits', (select count(*) from public.property_visits where owner_id = auth.uid() and status in ('requested', 'accepted') and visit_date >= current_date),
    'availableBeds', (select coalesce(sum(available_beds), 0) from public.properties where owner_id = auth.uid() and status in ('approved', 'paused')),
    'verification', (select verification_status from public.owner_profiles where user_id = auth.uid())
  )
$$;

-- ---------------------------------------------------------------------
-- ACCOUNT
-- ---------------------------------------------------------------------
create or replace function public.my_roles()
returns text[] language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(role::text), '{}') from public.user_roles where user_id = auth.uid()
$$;

create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public, auth as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Please log in first'; end if;
  delete from auth.users where id = v_uid;
end $$;

-- ---------------------------------------------------------------------
-- ADMIN
-- ---------------------------------------------------------------------
create or replace function public.admin_stats()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  perform public._require_admin();
  return jsonb_build_object(
    'users', (select count(*) from public.profiles),
    'students', (select count(distinct user_id) from public.user_roles where role = 'student'),
    'owners', (select count(distinct user_id) from public.user_roles where role = 'owner'),
    'properties', (select count(*) from public.properties),
    'activeProperties', (select count(*) from public.properties where status = 'approved'),
    'pendingApprovals', (select count(*) from public.properties where status = 'pending'),
    'verifiedProperties', (select count(*) from public.properties where is_verified),
    'pendingOwnerVerifications', (select count(*) from public.owner_profiles where verification_status = 'pending'),
    'enquiries', (select count(*) from public.enquiries),
    'bookings', (select count(*) from public.bookings),
    'confirmedBookings', (select count(*) from public.bookings where status in ('confirmed', 'completed')),
    'visits', (select count(*) from public.property_visits),
    'openReports', (select count(*) from public.reports where status in ('open', 'reviewing')),
    'possibleDuplicates', (select count(*) from public.properties where possible_duplicate_of is not null and status not in ('rejected', 'suspended')),
    'signups7d', (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    'enquiriesByDay', (select coalesce(jsonb_agg(jsonb_build_object('day', d::date, 'count', (select count(*) from public.enquiries e where e.created_at::date = d::date)) order by d), '[]')
                      from generate_series(current_date - 13, current_date, interval '1 day') d),
    'byCategory', (select coalesce(jsonb_object_agg(category, n), '{}') from (select category, count(*) n from public.properties where status = 'approved' group by 1) x),
    'byLocation', (select coalesce(jsonb_agg(jsonb_build_object('name', l.name, 'count', x.n) order by x.n desc), '[]')
                   from (select location_id, count(*) n from public.properties where status = 'approved' group by 1) x join public.locations l on l.id = x.location_id)
  );
end $$;

create or replace function public.admin_set_property_status(p_property uuid, p_status public.listing_status, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare pr public.properties;
begin
  perform public._require_admin();
  select * into pr from public.properties where id = p_property;
  if pr.id is null then raise exception 'Listing not found'; end if;
  perform public._trust();
  update public.properties set status = p_status, status_note = p_note,
    published_at = case when p_status = 'approved' then coalesce(published_at, now()) else published_at end,
    is_verified = case when p_status in ('rejected', 'suspended') then false else is_verified end
  where id = p_property;
  perform public.notify(pr.owner_id, 'listing', 'Listing ' || p_status::text,
    pr.name || ' is now ' || p_status::text || coalesce('. ' || p_note, '.'), '/owner/properties');
  perform public.log_admin('set_status:' || p_status::text, 'property', p_property::text, jsonb_build_object('note', p_note, 'from', pr.status));
end $$;

-- The badge is only given after the team has physically checked the listing.
create or replace function public.admin_verify_property(p_property uuid, p_verified boolean, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare pr public.properties;
begin
  perform public._require_admin();
  select * into pr from public.properties where id = p_property;
  if pr.id is null then raise exception 'Listing not found'; end if;
  if p_verified and pr.status <> 'approved' then raise exception 'Approve the listing before verifying it'; end if;
  if p_verified and pr.is_demo then raise exception 'Demo listings cannot be verified'; end if;
  perform public._trust();
  update public.properties set is_verified = p_verified, verified_at = case when p_verified then now() end where id = p_property;
  if p_verified then
    perform public.notify(pr.owner_id, 'listing', 'Listing verified', pr.name || ' now shows the Verified badge.', '/owner/properties');
  end if;
  perform public.log_admin(case when p_verified then 'verify' else 'unverify' end, 'property', p_property::text, jsonb_build_object('note', p_note));
end $$;

create or replace function public.admin_set_featured(p_property uuid, p_until timestamptz)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin();
  perform public._trust();
  update public.properties set is_featured = p_until is not null and p_until > now(), featured_until = p_until where id = p_property;
  perform public.log_admin(case when p_until is null then 'unfeature' else 'feature' end, 'property', p_property::text, jsonb_build_object('until', p_until));
end $$;

create or replace function public.admin_verify_owner(p_user uuid, p_status public.verification_status, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin();
  perform public._trust();
  update public.owner_profiles set verification_status = p_status, verification_note = p_note,
    verified_at = case when p_status = 'verified' then now() end,
    verified_by = case when p_status = 'verified' then auth.uid() end
  where user_id = p_user;
  if not found then raise exception 'Owner not found'; end if;
  perform public.notify(p_user, 'verification', 'Owner verification ' || p_status::text, coalesce(p_note, ''), '/owner/profile');
  perform public.log_admin('owner_' || p_status::text, 'owner', p_user::text, jsonb_build_object('note', p_note));
end $$;

create or replace function public.admin_block_user(p_user uuid, p_blocked boolean, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin();
  if p_user = auth.uid() then raise exception 'You cannot block yourself'; end if;
  perform public._trust();
  update public.profiles set is_blocked = p_blocked where id = p_user;
  if p_blocked then
    update public.properties set status = 'suspended', status_note = coalesce(p_note, 'Owner account blocked')
    where owner_id = p_user and status in ('approved', 'pending', 'paused');
  end if;
  perform public.log_admin(case when p_blocked then 'block' else 'unblock' end, 'user', p_user::text, jsonb_build_object('note', p_note));
end $$;

create or replace function public.admin_set_role(p_user uuid, p_role public.app_role, p_grant boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin();
  if p_grant then
    insert into public.user_roles (user_id, role) values (p_user, p_role) on conflict do nothing;
    if p_role = 'owner' then insert into public.owner_profiles (user_id) values (p_user) on conflict do nothing; end if;
  else
    if p_user = auth.uid() and p_role = 'admin' then raise exception 'You cannot remove your own admin role'; end if;
    delete from public.user_roles where user_id = p_user and role = p_role;
  end if;
  perform public.log_admin(case when p_grant then 'grant_' else 'revoke_' end || p_role::text, 'user', p_user::text);
end $$;

create or replace function public.admin_resolve_report(p_report uuid, p_status public.report_status, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare rp public.reports;
begin
  perform public._require_admin();
  update public.reports set status = p_status, admin_note = p_note,
    resolved_by = case when p_status in ('resolved', 'dismissed') then auth.uid() end,
    resolved_at = case when p_status in ('resolved', 'dismissed') then now() end
  where id = p_report returning * into rp;
  if rp.id is null then raise exception 'Report not found'; end if;
  perform public.notify(rp.reporter_id, 'report', 'Your report was ' || p_status::text, coalesce(p_note, 'Thank you for helping keep listings honest.'), null);
  perform public.log_admin('report_' || p_status::text, 'report', p_report::text, jsonb_build_object('note', p_note));
end $$;

create or replace function public.admin_set_review_status(p_review uuid, p_status text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin();
  perform public._trust();
  update public.reviews set status = p_status where id = p_review;
  perform public.log_admin('review_' || p_status, 'review', p_review::text);
end $$;

create or replace function public.admin_announce(p_title text, p_body text, p_audience text default 'all')
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  perform public._require_admin();
  insert into public.notifications (user_id, type, title, body)
  select p.id, 'announcement', left(p_title, 120), left(p_body, 1000) from public.profiles p
  where not p.is_blocked and (p_audience = 'all' or exists (select 1 from public.user_roles r where r.user_id = p.id and r.role::text = p_audience));
  get diagnostics n = row_count;
  perform public.log_admin('announce', 'notification', null, jsonb_build_object('title', p_title, 'audience', p_audience, 'count', n));
  return n;
end $$;

-- Public facts about a listing's owner (no personal data)
create or replace function public.property_owner_meta(p_property uuid)
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'ownerVerified', coalesce(op.verification_status = 'verified', false),
    'memberSince', pr2.created_at,
    'listings', (select count(*) from public.properties x where x.owner_id = pr.owner_id and x.status = 'approved'))
  from public.properties pr
  left join public.owner_profiles op on op.user_id = pr.owner_id
  left join public.profiles pr2 on pr2.id = pr.owner_id
  where pr.id = p_property and (pr.status = 'approved' or pr.owner_id = auth.uid() or public.is_admin())
$$;
-- =====================================================================
-- Row level security, grants and storage
-- =====================================================================

-- Can the current user see this property's child rows?
create or replace function public.can_see_property(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.properties pr where pr.id = p
    and (pr.status = 'approved' or pr.owner_id = auth.uid() or public.is_admin()))
$$;

create or replace function public.owns_property(p uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.properties pr where pr.id = p and (pr.owner_id = auth.uid() or public.is_admin()))
    and not public.is_blocked()
$$;

do $$ declare t text; begin
  foreach t in array array['locations','coaching_centres','amenities','profiles','user_roles','owner_profiles','properties',
    'property_contacts','room_types','property_amenities','property_images','property_videos','property_availability',
    'favourites','saved_searches','enquiries','property_visits','bookings','booking_status_history','payments','reviews',
    'reports','notifications','admin_activity_logs','app_settings','content_pages','roommate_profiles']
  loop execute format('alter table public.%I enable row level security', t); end loop;
end $$;

-- ---------- Reference data: everyone reads, admins write ----------
create policy "read locations" on public.locations for select using (is_active or public.is_admin());
create policy "admin locations" on public.locations for all using (public.is_admin()) with check (public.is_admin());
create policy "read coaching" on public.coaching_centres for select using (is_active or public.is_admin());
create policy "admin coaching" on public.coaching_centres for all using (public.is_admin()) with check (public.is_admin());
create policy "read amenities" on public.amenities for select using (true);
create policy "admin amenities" on public.amenities for all using (public.is_admin()) with check (public.is_admin());
create policy "read content" on public.content_pages for select using (true);
create policy "admin content" on public.content_pages for all using (public.is_admin()) with check (public.is_admin());
create policy "read public settings" on public.app_settings for select using (is_public or public.is_admin());
create policy "admin settings" on public.app_settings for all using (public.is_admin()) with check (public.is_admin());

-- ---------- People ----------
create policy "own profile" on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy "update own profile" on public.profiles for update using (id = auth.uid() or public.is_admin()) with check (id = auth.uid() or public.is_admin());
create policy "own roles" on public.user_roles for select using (user_id = auth.uid() or public.is_admin());
create policy "own owner profile" on public.owner_profiles for select using (user_id = auth.uid() or public.is_admin());
create policy "update own owner profile" on public.owner_profiles for update using (user_id = auth.uid() or public.is_admin()) with check (user_id = auth.uid() or public.is_admin());

-- ---------- Properties ----------
create policy "public sees approved, owners see own" on public.properties for select
  using (status = 'approved' or owner_id = auth.uid() or public.is_admin());
create policy "owners create" on public.properties for insert to authenticated
  with check (public.has_role('owner') and not public.is_blocked());
create policy "owners update own" on public.properties for update to authenticated
  using ((owner_id = auth.uid() and not public.is_blocked()) or public.is_admin())
  with check ((owner_id = auth.uid()) or public.is_admin());
create policy "owners delete own" on public.properties for delete to authenticated
  using (owner_id = auth.uid() or public.is_admin());

-- Contact numbers: owner and admin only. Students get them via reveal_contact().
create policy "owner contacts" on public.property_contacts for all to authenticated
  using (public.owns_property(property_id)) with check (public.owns_property(property_id));

do $$ declare t text; begin
  foreach t in array array['room_types','property_amenities','property_images','property_videos'] loop
    execute format('create policy "read with listing" on public.%I for select using (public.can_see_property(property_id))', t);
    execute format('create policy "owner writes" on public.%I for all to authenticated using (public.owns_property(property_id)) with check (public.owns_property(property_id))', t);
  end loop;
end $$;
create policy "owner reads history" on public.property_availability for select using (public.owns_property(property_id));

-- ---------- Students ----------
create policy "own favourites" on public.favourites for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid() and public.can_see_property(property_id));
create policy "own saved searches" on public.saved_searches for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own notifications" on public.notifications for select using (user_id = auth.uid());
create policy "mark notifications read" on public.notifications for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "delete own notifications" on public.notifications for delete using (user_id = auth.uid());

create policy "parties see enquiries" on public.enquiries for select
  using (student_id = auth.uid() or owner_id = auth.uid() or public.is_admin());

create policy "parties see visits" on public.property_visits for select
  using (student_id = auth.uid() or owner_id = auth.uid() or public.is_admin());
create policy "students request visits" on public.property_visits for insert to authenticated
  with check (student_id = auth.uid() and not public.is_blocked());

create policy "parties see bookings" on public.bookings for select
  using (student_id = auth.uid() or owner_id = auth.uid() or public.is_admin());
create policy "students request bookings" on public.bookings for insert to authenticated
  with check (student_id = auth.uid() and not public.is_blocked());
create policy "parties see booking history" on public.booking_status_history for select
  using (exists (select 1 from public.bookings b where b.id = booking_id and (b.student_id = auth.uid() or b.owner_id = auth.uid() or public.is_admin())));
create policy "parties see payments" on public.payments for select
  using (exists (select 1 from public.bookings b where b.id = booking_id and (b.student_id = auth.uid() or b.owner_id = auth.uid() or public.is_admin())));

create policy "read published reviews" on public.reviews for select using (status = 'published' or user_id = auth.uid() or public.is_admin());
create policy "write own review" on public.reviews for insert to authenticated with check (user_id = auth.uid() and not public.is_blocked());
create policy "edit own review" on public.reviews for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "delete own review" on public.reviews for delete to authenticated using (user_id = auth.uid() or public.is_admin());

create policy "file reports" on public.reports for insert to authenticated with check (reporter_id = auth.uid() and not public.is_blocked());
create policy "see own reports" on public.reports for select using (reporter_id = auth.uid() or public.is_admin());

create policy "admins read logs" on public.admin_activity_logs for select using (public.is_admin());

-- Roommate finder: visible profiles are seen only by other users who share one.
create policy "own roommate profile" on public.roommate_profiles for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "see visible roommates" on public.roommate_profiles for select to authenticated
  using (is_visible and exists (select 1 from public.roommate_profiles me where me.user_id = auth.uid() and me.is_visible));

-- ---------- Grants ----------
grant usage on schema public to anon, authenticated;
grant select on all tables in schema public to anon, authenticated;
grant insert, update, delete on all tables in schema public to authenticated;
revoke insert, update, delete on public.payments, public.admin_activity_logs, public.booking_status_history,
  public.enquiries, public.property_availability, public.user_roles from authenticated;
revoke select on public.property_contacts from anon;
grant usage on all sequences in schema public to authenticated;
grant execute on all functions in schema public to anon, authenticated;
revoke execute on function public.notify(uuid, text, text, text, text), public.notify_admins(text, text, text, text),
  public.log_admin(text, text, text, jsonb), public._trust() from anon, authenticated;

-- ---------- Storage ----------
-- property-media: public images/videos, each owner writes only in their own folder (<user id>/...)
-- owner-docs: private ID documents, readable by the owner and admins only
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('property-media', 'property-media', true, 52428800, array['image/jpeg','image/png','image/webp','video/mp4','video/webm']),
  ('owner-docs', 'owner-docs', false, 10485760, array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do nothing;

create policy "media read" on storage.objects for select using (bucket_id = 'property-media');
create policy "media owner write" on storage.objects for insert to authenticated
  with check (bucket_id = 'property-media' and (storage.foldername(name))[1] = auth.uid()::text and public.has_role('owner') and not public.is_blocked());
create policy "media owner update" on storage.objects for update to authenticated
  using (bucket_id = 'property-media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "media owner delete" on storage.objects for delete to authenticated
  using (bucket_id = 'property-media' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
create policy "docs owner write" on storage.objects for insert to authenticated
  with check (bucket_id = 'owner-docs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "docs owner or admin read" on storage.objects for select to authenticated
  using (bucket_id = 'owner-docs' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
-- =====================================================================
-- Reference data and DEMO listings. Every demo row has is_demo = true,
-- demo phone numbers that the app never dials, and sample pictures.
-- Delete them before launch:  delete from properties where is_demo;
-- =====================================================================

insert into public.locations (slug, name, name_hi, lat, lng, is_popular, sort) values
  ('piprali-road', 'Piprali Road', 'पिपराली रोड', 27.6235, 75.1525, true, 0),
  ('nawalgarh-road', 'Nawalgarh Road', 'नवलगढ़ रोड', 27.6205, 75.161, true, 1),
  ('bajaj-road', 'Bajaj Road', 'बजाज रोड', 27.615, 75.148, true, 2),
  ('sanwali-road', 'Sanwali Road', 'सांवली रोड', 27.604, 75.153, true, 3),
  ('railway-station', 'Railway Station area', 'रेलवे स्टेशन क्षेत्र', 27.608, 75.133, true, 4),
  ('jaipur-road', 'Jaipur Road', 'जयपुर रोड', 27.599, 75.156, false, 5),
  ('radhakishanpura', 'Radhakishanpura', 'राधाकिशनपुरा', 27.615, 75.144, false, 6),
  ('silver-jubilee-road', 'Silver Jubilee Road', 'सिल्वर जुबली रोड', 27.612, 75.14, false, 7),
  ('fatehpur-road', 'Fatehpur Road', 'फतेहपुर रोड', 27.626, 75.13, false, 8),
  ('shiv-colony', 'Shiv Colony', 'शिव कॉलोनी', 27.618, 75.156, false, 9)
on conflict (slug) do nothing;

insert into public.coaching_centres (slug, name, location_id, lat, lng, is_sample) values
  ('sikar-coaching-hub', 'Sikar Coaching Hub (Piprali Road)', (select id from public.locations where slug = 'piprali-road'), 27.624, 75.1535, true),
  ('clc-sikar', 'CLC Sikar', (select id from public.locations where slug = 'piprali-road'), 27.6228, 75.151, true),
  ('matrix-academy', 'Matrix Academy', (select id from public.locations where slug = 'piprali-road'), 27.6252, 75.1548, true),
  ('gurukripa', 'Gurukripa Career Institute', (select id from public.locations where slug = 'nawalgarh-road'), 27.621, 75.1622, true),
  ('prince-academy', 'Prince Academy', (select id from public.locations where slug = 'nawalgarh-road'), 27.6198, 75.1598, true),
  ('other-coaching', 'Other coaching centres (Bajaj Road)', (select id from public.locations where slug = 'bajaj-road'), 27.6155, 75.149, true)
on conflict (slug) do nothing;

insert into public.amenities (id, label, label_hi, icon, sort) values
  ('food', 'Food included', 'खाना शामिल', 'utensils', 0),
  ('wifi', 'Wi-Fi', 'वाई-फ़ाई', 'wifi', 1),
  ('ac', 'AC', 'एसी', 'snowflake', 2),
  ('attached_bathroom', 'Attached bathroom', 'अटैच्ड बाथरूम', 'bath', 3),
  ('laundry', 'Laundry', 'लॉन्ड्री', 'shirt', 4),
  ('parking', 'Parking', 'पार्किंग', 'car', 5),
  ('cctv', 'CCTV', 'सीसीटीवी', 'cctv', 6),
  ('power_backup', 'Power backup', 'पावर बैकअप', 'zap', 7),
  ('ro_water', 'RO water', 'आरओ पानी', 'droplet', 8),
  ('study_table', 'Study table', 'स्टडी टेबल', 'book', 9),
  ('housekeeping', 'Housekeeping', 'हाउसकीपिंग', 'sparkles', 10),
  ('geyser', 'Geyser', 'गीज़र', 'flame', 11),
  ('warden', 'Warden on site', 'वार्डन मौजूद', 'shield', 12),
  ('biometric', 'Biometric entry', 'बायोमेट्रिक एंट्री', 'fingerprint', 13),
  ('library', 'Library / study hall', 'लाइब्रेरी', 'library', 14),
  ('fridge', 'Fridge', 'फ्रिज', 'box', 15)
on conflict (id) do nothing;

insert into public.app_settings (key, value) values
  ('payments_enabled', 'false'::jsonb),
  ('payment_methods', '["Pay the owner directly after visiting"]'::jsonb),
  ('auth_methods', '{"email_otp": true, "phone_otp": false, "google": false}'::jsonb),
  ('support_phone', 'null'::jsonb),
  ('support_email', 'null'::jsonb),
  ('city', '"Sikar"'::jsonb),
  ('brokerage_default', '0'::jsonb),
  ('booking_terms', '"A booking request is not a confirmed booking. The owner must accept it, and you confirm it after. Visit the property before paying anything."'::jsonb)
on conflict (key) do nothing;

insert into public.content_pages (slug, title, title_hi, body) values
  ('safety', 'Stay safe while renting', 'सुरक्षित रहें', '1. Always visit the property before paying anything.
2. Never send money to someone you have not met, or to an account that is not the owner''s.
3. Ask for a written receipt for rent and deposit.
4. Read the house rules, notice period and refund terms before you move in.
5. We never ask for advance payment on behalf of owners. Report any listing that does.
6. Report listings that look fake, are already rented, or ask for money before a visit.'),
  ('booking-terms', 'Booking terms and cancellation', 'बुकिंग नियम', 'A booking request is a request, not a confirmed booking. The owner reviews it and can accept, reject, ask you to visit first, or suggest another room. After the owner accepts, you confirm to reserve the bed. You can cancel before or after confirming from My bookings. Online payment is not available yet; pay the owner directly only after visiting, and ask for a receipt. Refunds of deposit are agreed between you and the owner; check the owner''s terms before paying.'),
  ('privacy', 'Privacy policy', 'गोपनीयता नीति', '[DRAFT — have this reviewed before launch]
We collect your name, phone or email, and the preferences you enter to help you find accommodation. Owners see the name and phone number you enter in a visit or booking request. Owner phone numbers are shown only to logged-in users who choose to view them, and each view is recorded. You can delete your account from Profile > Delete account, which removes your profile, favourites, requests and notifications.'),
  ('terms', 'Terms and conditions', 'नियम और शर्तें', '[DRAFT — have this reviewed before launch]
The platform connects students with property owners. We do not own the listed properties and do not collect rent. Owners must list accurate details and may not charge brokerage through the platform. We may remove listings or block accounts that are fake, misleading or unsafe.'),
  ('help', 'Help and support', 'सहायता', 'Search by area or coaching centre, open a listing, and use View contact, Schedule a visit or Request booking. Track everything in My bookings. Owners: register as an owner, add your property in 8 steps and submit it for approval. For help, use the support contact shown below.')
on conflict (slug) do nothing;

-- Demo listings (bypass the owner guards while seeding)
select set_config('app.trusted', 'on', false);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('47229389-571a-a876-6c30-7511b2b9437a', null, 'Shree Balaji Boys Hostel', 'hostel', 'Shree Balaji Boys Hostel is a student hostel on Piprali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.61970, 75.15070, 'boys', 'furnished',
  null, 'students', 'both', 14, 2700, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', true, true, now() - interval '21 days', now() - interval '21 days', 387, 23);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('47229389-571a-a876-6c30-7511b2b9437a', 'triple', 2700, 2700, 18, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('47229389-571a-a876-6c30-7511b2b9437a', 'double', 3600, 3600, 4, 1, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('47229389-571a-a876-6c30-7511b2b9437a', 'cctv'), ('47229389-571a-a876-6c30-7511b2b9437a', 'food'), ('47229389-571a-a876-6c30-7511b2b9437a', 'housekeeping'), ('47229389-571a-a876-6c30-7511b2b9437a', 'library'), ('47229389-571a-a876-6c30-7511b2b9437a', 'power_backup'), ('47229389-571a-a876-6c30-7511b2b9437a', 'ro_water'), ('47229389-571a-a876-6c30-7511b2b9437a', 'study_table'), ('47229389-571a-a876-6c30-7511b2b9437a', 'warden'), ('47229389-571a-a876-6c30-7511b2b9437a', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('47229389-571a-a876-6c30-7511b2b9437a', 'demo/hostel-3.webp', 0, true, 'Sample picture'), ('47229389-571a-a876-6c30-7511b2b9437a', 'demo/mess.webp', 1, false, 'Sample picture'), ('47229389-571a-a876-6c30-7511b2b9437a', 'demo/hostel-1.webp', 2, false, 'Sample picture'), ('47229389-571a-a876-6c30-7511b2b9437a', 'demo/hostel-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('47229389-571a-a876-6c30-7511b2b9437a', '9000000001', '9000000001', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', null, 'Student Paradise Hostel', 'hostel', 'Student Paradise Hostel is a student hostel on Nawalgarh Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.61822, 75.16311, 'boys', 'furnished',
  null, 'students', 'long', 15, 3200, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '59 days', now() - interval '59 days', 100, 39);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'triple', 3200, 3200, 24, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'double', 3500, 3500, 12, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'double', 6600, 6600, 4, 2, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'ac'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'attached_bathroom'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'biometric'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'cctv'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'food'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'geyser'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'laundry'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'power_backup'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'ro_water'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'study_table'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'warden');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'demo/hostel-3.webp', 0, true, 'Sample picture'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'demo/hostel-1.webp', 1, false, 'Sample picture'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'demo/mess.webp', 2, false, 'Sample picture'), ('29a3b2e9-5d65-a441-d588-42dea2bc372f', 'demo/hostel-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('29a3b2e9-5d65-a441-d588-42dea2bc372f', '9000000002', '9000000002', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', null, 'Success Point Hostel', 'hostel', 'Success Point Hostel is a student hostel on Bajaj Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Bajaj Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'bajaj-road'), 27.61384, 75.14936, 'any', 'furnished',
  null, 'students', 'long', 14, 2200, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '73 days', now() - interval '73 days', 490, 16);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'triple', 2200, 2200, 9, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'double', 5100, 5100, 8, 0, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'biometric'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'cctv'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'food'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'fridge'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'housekeeping'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'library'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'parking'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'power_backup'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'ro_water'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'study_table'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'warden'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'demo/hostel-3.webp', 0, true, 'Sample picture'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'demo/mess.webp', 1, false, 'Sample picture'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'demo/hostel-2.webp', 2, false, 'Sample picture'), ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', 'demo/room-bunk.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('366eb16f-508e-bad7-b7c9-3acfe059a0ee', '9000000003', '9000000003', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('dc5c0eed-8da0-365b-f898-97b9405cacec', null, 'Saraswati Girls Hostel', 'hostel', 'Saraswati Girls Hostel is a student hostel on Sanwali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60317, 75.15632, 'girls', 'furnished',
  null, 'students', 'long', 24, 3400, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '68 days', now() - interval '68 days', 621, 19);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'triple', 3400, 3400, 18, 9, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'double', 3600, 3600, 10, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'double', 6200, 6200, 10, 1, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'ac'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'attached_bathroom'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'cctv'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'food'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'geyser'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'laundry'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'library'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'power_backup'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'ro_water'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'study_table'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'warden'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'demo/hostel-1.webp', 0, true, 'Sample picture'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'demo/mess.webp', 1, false, 'Sample picture'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'demo/hostel-2.webp', 2, false, 'Sample picture'), ('dc5c0eed-8da0-365b-f898-97b9405cacec', 'demo/hostel-3.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('dc5c0eed-8da0-365b-f898-97b9405cacec', '9000000004', '9000000004', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', null, 'Shyam Boys Hostel', 'hostel', 'Shyam Boys Hostel is a student hostel on Piprali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62494, 75.14942, 'boys', 'furnished',
  null, 'students', 'long', 30, 2800, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '3 days', now() - interval '3 days', 129, 15);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'triple', 2800, 2800, 15, 2, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'double', 5200, 5200, 12, 6, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'double', 6400, 6400, 4, 0, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'ac'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'attached_bathroom'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'biometric'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'cctv'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'food'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'fridge'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'power_backup'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'ro_water'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'study_table'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'warden'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'demo/hostel-1.webp', 0, true, 'Sample picture'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'demo/hostel-2.webp', 1, false, 'Sample picture'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'demo/mess.webp', 2, false, 'Sample picture'), ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', 'demo/hostel-3.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('e0f3eab0-5cec-4eb5-edd9-68311ca35cfb', '9000000005', '9000000005', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('7394988f-847f-d9b4-e64d-1bcb702753a1', null, 'Vidya Vihar Girls Hostel', 'hostel', 'Vidya Vihar Girls Hostel is a student hostel on Bajaj Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Bajaj Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'bajaj-road'), 27.61292, 75.14593, 'girls', 'furnished',
  null, 'students', 'both', 18, 2200, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '48 days', now() - interval '48 days', 301, 0);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'triple', 2200, 2200, 24, 1, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'double', 3400, 3400, 6, 3, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'cctv'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'food'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'power_backup'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'ro_water'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'warden'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'demo/room-bunk.webp', 0, true, 'Sample picture'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'demo/hostel-2.webp', 1, false, 'Sample picture'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'demo/hostel-3.webp', 2, false, 'Sample picture'), ('7394988f-847f-d9b4-e64d-1bcb702753a1', 'demo/hostel-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('7394988f-847f-d9b4-e64d-1bcb702753a1', '9000000006', '9000000006', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('18d0752b-1825-bc54-30be-b45f683514f2', null, 'Aarohi Girls Hostel', 'hostel', 'Aarohi Girls Hostel is a student hostel on Piprali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62148, 75.14901, 'girls', 'furnished',
  null, 'students', 'both', 16, 2000, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date + 30, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '104 days', now() - interval '104 days', 244, 40);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('18d0752b-1825-bc54-30be-b45f683514f2', 'triple', 2000, 2000, 6, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('18d0752b-1825-bc54-30be-b45f683514f2', 'double', 5000, 5000, 6, 0, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('18d0752b-1825-bc54-30be-b45f683514f2', 'cctv'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'food'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'geyser'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'housekeeping'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'laundry'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'power_backup'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'ro_water'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'study_table'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'warden');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('18d0752b-1825-bc54-30be-b45f683514f2', 'demo/mess.webp', 0, true, 'Sample picture'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'demo/hostel-1.webp', 1, false, 'Sample picture'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'demo/room-bunk.webp', 2, false, 'Sample picture'), ('18d0752b-1825-bc54-30be-b45f683514f2', 'demo/hostel-3.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('18d0752b-1825-bc54-30be-b45f683514f2', '9000000007', '9000000007', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', null, 'Toppers Den Hostel', 'hostel', 'Toppers Den Hostel is a student hostel on Sanwali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60283, 75.15229, 'any', 'furnished',
  null, 'students', 'long', 14, 2100, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '7 days', now() - interval '7 days', 827, 28);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'triple', 2100, 2100, 6, 2, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'double', 5300, 5300, 16, 0, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'cctv'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'food'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'geyser'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'housekeeping'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'laundry'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'power_backup'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'ro_water'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'study_table'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'warden'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'demo/hostel-2.webp', 0, true, 'Sample picture'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'demo/mess.webp', 1, false, 'Sample picture'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'demo/room-bunk.webp', 2, false, 'Sample picture'), ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', 'demo/hostel-3.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('d605e770-8a63-f881-ffd0-f9d5a6f2f7b8', '9000000008', '9000000008', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', null, 'Shekhawati Boys Hostel', 'hostel', 'Shekhawati Boys Hostel is a student hostel on Piprali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62725, 75.15591, 'boys', 'furnished',
  null, 'students', 'long', 32, 2600, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the temple and the vegetable market', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '8 days', now() - interval '8 days', 785, 26);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'triple', 2700, 2700, 6, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'double', 3700, 3700, 10, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'double', 7000, 7000, 8, 4, true, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'four', 2600, 2600, 28, 1, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'ac'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'attached_bathroom'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'cctv'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'food'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'geyser'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'housekeeping'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'laundry'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'parking'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'power_backup'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'ro_water'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'study_table'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'warden'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'demo/hostel-3.webp', 0, true, 'Sample picture'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'demo/room-bunk.webp', 1, false, 'Sample picture'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'demo/hostel-1.webp', 2, false, 'Sample picture'), ('d9f195d0-1482-2f53-8201-0c62f5f59b22', 'demo/mess.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('d9f195d0-1482-2f53-8201-0c62f5f59b22', '9000000009', '9000000009', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('43e42caf-8181-a8cc-3691-47eb89a2688b', null, 'Gyan Ganga Girls Hostel', 'hostel', 'Gyan Ganga Girls Hostel is a student hostel on Nawalgarh Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.61705, 75.15754, 'girls', 'furnished',
  null, 'students', 'both', 28, 2700, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '10 days', now() - interval '10 days', 864, 60);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'triple', 2700, 2700, 6, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'double', 4400, 4400, 14, 7, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'double', 7300, 7300, 8, 0, true, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'four', 2900, 2900, 12, 2, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'ac'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'attached_bathroom'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'cctv'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'food'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'geyser'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'parking'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'power_backup'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'ro_water'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'study_table'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'warden'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'demo/hostel-1.webp', 0, true, 'Sample picture'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'demo/hostel-2.webp', 1, false, 'Sample picture'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'demo/mess.webp', 2, false, 'Sample picture'), ('43e42caf-8181-a8cc-3691-47eb89a2688b', 'demo/hostel-3.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('43e42caf-8181-a8cc-3691-47eb89a2688b', '9000000010', '9000000010', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('40497b71-7d10-6c60-8162-7cf1439472e6', null, 'Navodaya Boys Hostel', 'hostel', 'Navodaya Boys Hostel is a student hostel on Nawalgarh Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.62397, 75.16405, 'boys', 'furnished',
  null, 'students', 'long', 12, 2700, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '110 days', now() - interval '110 days', 164, 48);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('40497b71-7d10-6c60-8162-7cf1439472e6', 'triple', 2700, 2700, 21, 10, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('40497b71-7d10-6c60-8162-7cf1439472e6', 'double', 4300, 4300, 4, 2, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('40497b71-7d10-6c60-8162-7cf1439472e6', 'double', 6900, 6900, 8, 0, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('40497b71-7d10-6c60-8162-7cf1439472e6', 'ac'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'attached_bathroom'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'food'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'housekeeping'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'laundry'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'library'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'parking'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'power_backup'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'ro_water'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'warden'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('40497b71-7d10-6c60-8162-7cf1439472e6', 'demo/hostel-1.webp', 0, true, 'Sample picture'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'demo/mess.webp', 1, false, 'Sample picture'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'demo/hostel-3.webp', 2, false, 'Sample picture'), ('40497b71-7d10-6c60-8162-7cf1439472e6', 'demo/room-bunk.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('40497b71-7d10-6c60-8162-7cf1439472e6', '9000000011', '9000000011', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', null, 'Kalpana Girls Hostel', 'hostel', 'Kalpana Girls Hostel is a student hostel on Piprali Road, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62024, 75.15189, 'girls', 'furnished',
  null, 'students', 'long', 9, 2800, 0, null, 'Included in rent', true, null, 0,
  'No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '27 days', now() - interval '27 days', 290, 34);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'triple', 2800, 2800, 12, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'double', 3300, 3300, 12, 6, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'double', 5900, 5900, 4, 1, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'ac'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'attached_bathroom'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'food'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'geyser'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'housekeeping'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'power_backup'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'ro_water'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'study_table'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'warden'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'demo/mess.webp', 0, true, 'Sample picture'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'demo/hostel-3.webp', 1, false, 'Sample picture'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'demo/hostel-2.webp', 2, false, 'Sample picture'), ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', 'demo/room-bunk.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('1a50aec3-aabc-25fa-3fe1-2e47ae9bec36', '9000000012', '9000000012', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('38f16a81-787f-2425-dbcc-c47709e9db0a', null, 'Royal Girls PG', 'pg', 'Royal Girls PG offers furnished rooms with food on Bajaj Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Bajaj Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'bajaj-road'), 27.61724, 75.15107, 'girls', 'furnished',
  null, 'both', 'both', 8, 4800, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the temple and the vegetable market', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '112 days', now() - interval '112 days', 711, 14);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'double', 4800, 4800, 6, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'single', 7400, 7400, 8, 3, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'attached_bathroom'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'biometric'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'cctv'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'food'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'laundry'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'library'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'power_backup'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'ro_water'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'demo/mess.webp', 0, true, 'Sample picture'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'demo/pg-2.webp', 1, false, 'Sample picture'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'demo/room-double.webp', 2, false, 'Sample picture'), ('38f16a81-787f-2425-dbcc-c47709e9db0a', 'demo/pg-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('38f16a81-787f-2425-dbcc-c47709e9db0a', '9000000013', '9000000013', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('504d281f-c953-5b63-ba81-edd9587ef344', null, 'Sunrise PG', 'pg', 'Sunrise PG offers furnished rooms with food on Nawalgarh Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.62303, 75.16068, 'any', 'furnished',
  null, 'both', 'long', 20, 4400, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', true, true, now() - interval '56 days', now() - interval '56 days', 737, 19);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('504d281f-c953-5b63-ba81-edd9587ef344', 'double', 4400, 4400, 10, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('504d281f-c953-5b63-ba81-edd9587ef344', 'single', 6200, 6200, 8, 4, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('504d281f-c953-5b63-ba81-edd9587ef344', 'ac'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'attached_bathroom'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'biometric'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'food'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'fridge'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'geyser'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'parking'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'power_backup'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'ro_water'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('504d281f-c953-5b63-ba81-edd9587ef344', 'demo/pg-2.webp', 0, true, 'Sample picture'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'demo/room-double.webp', 1, false, 'Sample picture'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'demo/mess.webp', 2, false, 'Sample picture'), ('504d281f-c953-5b63-ba81-edd9587ef344', 'demo/pg-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('504d281f-c953-5b63-ba81-edd9587ef344', '9000000014', '9000000014', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', null, 'Matrix Residency', 'pg', 'Matrix Residency offers furnished rooms with food on Sanwali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60485, 75.15309, 'any', 'furnished',
  null, 'both', 'both', 12, 4100, 0, 8, 'As per sub-meter, ₹8/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '86 days', now() - interval '86 days', 119, 15);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'double', 4700, 4700, 4, 2, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'single', 7300, 7300, 7, 1, true, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'triple', 4100, 4100, 12, 2, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'ac'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'attached_bathroom'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'biometric'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'cctv'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'food'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'geyser'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'laundry'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'parking'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'power_backup'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'ro_water'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'demo/pg-1.webp', 0, true, 'Sample picture'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'demo/room-double.webp', 1, false, 'Sample picture'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'demo/room-single.webp', 2, false, 'Sample picture'), ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', 'demo/pg-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('bf85bf0e-ad64-b56c-610f-aa3ff0bbac67', '9000000015', '9000000015', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', null, 'Scholar''s Home', 'pg', 'Scholar''s Home offers furnished rooms with food on Nawalgarh Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.62142, 75.15941, 'any', 'furnished',
  null, 'both', 'both', 27, 4400, 0, 9, 'As per sub-meter, ₹9/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '6 days', now() - interval '6 days', 690, 6);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'double', 5200, 5200, 12, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'single', 5500, 5500, 5, 1, true, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'triple', 4400, 4400, 18, 1, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'ac'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'attached_bathroom'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'biometric'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'cctv'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'food'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'geyser'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'library'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'parking'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'power_backup'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'ro_water'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'study_table'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'demo/room-double.webp', 0, true, 'Sample picture'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'demo/pg-1.webp', 1, false, 'Sample picture'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'demo/pg-2.webp', 2, false, 'Sample picture'), ('9c7c7377-79a2-8903-fbe3-3b243eae0032', 'demo/mess.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('9c7c7377-79a2-8903-fbe3-3b243eae0032', '9000000016', '9000000016', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('e4347d51-c158-1092-f335-cba3513a7052', null, 'Sikar Student Living', 'pg', 'Sikar Student Living offers furnished rooms with food on Piprali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62314, 75.15559, 'any', 'furnished',
  null, 'both', 'both', 30, 4100, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '77 days', now() - interval '77 days', 475, 60);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e4347d51-c158-1092-f335-cba3513a7052', 'double', 5300, 5300, 6, 0, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e4347d51-c158-1092-f335-cba3513a7052', 'single', 6100, 6100, 8, 0, false, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e4347d51-c158-1092-f335-cba3513a7052', 'triple', 4100, 4100, 6, 1, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('e4347d51-c158-1092-f335-cba3513a7052', 'attached_bathroom'), ('e4347d51-c158-1092-f335-cba3513a7052', 'food'), ('e4347d51-c158-1092-f335-cba3513a7052', 'geyser'), ('e4347d51-c158-1092-f335-cba3513a7052', 'power_backup'), ('e4347d51-c158-1092-f335-cba3513a7052', 'ro_water'), ('e4347d51-c158-1092-f335-cba3513a7052', 'study_table'), ('e4347d51-c158-1092-f335-cba3513a7052', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('e4347d51-c158-1092-f335-cba3513a7052', 'demo/room-single.webp', 0, true, 'Sample picture'), ('e4347d51-c158-1092-f335-cba3513a7052', 'demo/mess.webp', 1, false, 'Sample picture'), ('e4347d51-c158-1092-f335-cba3513a7052', 'demo/pg-1.webp', 2, false, 'Sample picture'), ('e4347d51-c158-1092-f335-cba3513a7052', 'demo/room-double.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('e4347d51-c158-1092-f335-cba3513a7052', '9000000017', '9000000017', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('620e99d3-3b33-f3d8-269c-d696236c7b87', null, 'Comfort Zone PG', 'pg', 'Comfort Zone PG offers furnished rooms with food on Sanwali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60490, 75.15475, 'any', 'furnished',
  null, 'both', 'both', 18, 5100, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '11 days', now() - interval '11 days', 302, 12);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'double', 5100, 5100, 6, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'single', 6800, 6800, 5, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'attached_bathroom'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'cctv'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'food'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'geyser'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'housekeeping'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'library'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'power_backup'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'ro_water'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'demo/pg-2.webp', 0, true, 'Sample picture'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'demo/room-double.webp', 1, false, 'Sample picture'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'demo/mess.webp', 2, false, 'Sample picture'), ('620e99d3-3b33-f3d8-269c-d696236c7b87', 'demo/room-single.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('620e99d3-3b33-f3d8-269c-d696236c7b87', '9000000018', '9000000018', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', null, 'Green Leaf PG', 'pg', 'Green Leaf PG offers furnished rooms with food on Nawalgarh Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.62215, 75.15751, 'any', 'furnished',
  null, 'both', 'long', 16, 4800, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '70 days', now() - interval '70 days', 269, 8);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'double', 4800, 4800, 6, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'single', 6500, 6500, 8, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'attached_bathroom'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'food'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'geyser'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'laundry'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'power_backup'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'ro_water'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'demo/room-single.webp', 0, true, 'Sample picture'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'demo/room-double.webp', 1, false, 'Sample picture'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'demo/pg-1.webp', 2, false, 'Sample picture'), ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', 'demo/pg-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('3875394c-e5d6-f6e6-9a6e-c2f5ccc42903', '9000000019', '9000000019', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', null, 'Krishna Girls PG', 'pg', 'Krishna Girls PG offers furnished rooms with food on Sanwali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60176, 75.15249, 'girls', 'furnished',
  null, 'both', 'long', 16, 3500, 0, 10, 'As per sub-meter, ₹10/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '59 days', now() - interval '59 days', 812, 9);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'double', 3500, 3500, 10, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'single', 6700, 6700, 3, 0, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'ac'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'attached_bathroom'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'biometric'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'food'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'fridge'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'geyser'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'housekeeping'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'library'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'power_backup'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'ro_water'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'study_table'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'demo/room-double.webp', 0, true, 'Sample picture'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'demo/room-single.webp', 1, false, 'Sample picture'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'demo/pg-2.webp', 2, false, 'Sample picture'), ('e1301617-c2df-f335-5666-6f9f53ac2ab9', 'demo/pg-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('e1301617-c2df-f335-5666-6f9f53ac2ab9', '9000000020', '9000000020', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', null, 'Elite Boys PG', 'pg', 'Elite Boys PG offers furnished rooms with food on Sanwali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60223, 75.15661, 'boys', 'furnished',
  null, 'both', 'both', 8, 4800, 0, 8, 'As per sub-meter, ₹8/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Close to a hospital and medical stores', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '99 days', now() - interval '99 days', 696, 55);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'double', 4800, 4800, 14, 2, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'single', 6300, 6300, 3, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'attached_bathroom'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'food'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'fridge'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'geyser'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'housekeeping'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'laundry'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'power_backup'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'ro_water'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'study_table'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'demo/room-double.webp', 0, true, 'Sample picture'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'demo/room-single.webp', 1, false, 'Sample picture'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'demo/mess.webp', 2, false, 'Sample picture'), ('9b749245-9b1b-c895-2af4-3ab75e6fea07', 'demo/pg-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('9b749245-9b1b-c895-2af4-3ab75e6fea07', '9000000021', '9000000021', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('a9597663-6daa-2e68-8861-fe1858e25888', null, 'Harmony PG', 'pg', 'Harmony PG offers furnished rooms with food on Piprali Road. Good for students and young professionals who want home-cooked meals and a calm place to study.', 'Near Piprali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'piprali-road'), 27.62572, 75.14981, 'any', 'furnished',
  null, 'both', 'both', 10, 4400, 0, 8, 'As per sub-meter, ₹8/unit', true, null, 0,
  'Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.', '06:00', '21:00', 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '6 days', now() - interval '6 days', 291, 3);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('a9597663-6daa-2e68-8861-fe1858e25888', 'double', 4400, 4400, 12, 3, false, false);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('a9597663-6daa-2e68-8861-fe1858e25888', 'single', 5800, 5800, 5, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('a9597663-6daa-2e68-8861-fe1858e25888', 'attached_bathroom'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'cctv'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'food'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'geyser'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'housekeeping'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'power_backup'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'ro_water'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'study_table'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('a9597663-6daa-2e68-8861-fe1858e25888', 'demo/mess.webp', 0, true, 'Sample picture'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'demo/pg-1.webp', 1, false, 'Sample picture'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'demo/room-double.webp', 2, false, 'Sample picture'), ('a9597663-6daa-2e68-8861-fe1858e25888', 'demo/room-single.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('a9597663-6daa-2e68-8861-fe1858e25888', '9000000022', '9000000022', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', null, 'Dream Stay Rooms', 'room', 'Independent room in a family house on Jaipur Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Jaipur Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'jaipur-road'), 27.59555, 75.15718, 'any', 'furnished',
  null, 'both', 'both', 8, 4000, 0, 10, 'As per sub-meter, ₹10/unit', true, 2500, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', true, true, now() - interval '94 days', now() - interval '94 days', 545, 37);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'single', 4000, 4000, 4, 3, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'attached_bathroom'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'cctv'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'food'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'geyser'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'power_backup'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'ro_water'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'demo/room-study.webp', 0, true, 'Sample picture'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'demo/building-1.webp', 1, false, 'Sample picture'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'demo/room-double.webp', 2, false, 'Sample picture'), ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', 'demo/room-single.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('da09dfa0-5282-8d80-44b5-91f797ac6aa8', '9000000023', '9000000023', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('680bac63-b856-d035-3dc9-829015eabb27', null, 'Shyam Residency', 'room', 'Independent room in a family house on Sanwali Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60665, 75.14969, 'any', 'furnished',
  null, 'both', 'both', 3, 6800, 0, 10, 'As per sub-meter, ₹10/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '25 days', now() - interval '25 days', 82, 30);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('680bac63-b856-d035-3dc9-829015eabb27', 'single', 6800, 6800, 5, 3, true, true);
insert into public.property_amenities (property_id, amenity_id) values ('680bac63-b856-d035-3dc9-829015eabb27', 'ac'), ('680bac63-b856-d035-3dc9-829015eabb27', 'attached_bathroom'), ('680bac63-b856-d035-3dc9-829015eabb27', 'cctv'), ('680bac63-b856-d035-3dc9-829015eabb27', 'fridge'), ('680bac63-b856-d035-3dc9-829015eabb27', 'geyser'), ('680bac63-b856-d035-3dc9-829015eabb27', 'laundry'), ('680bac63-b856-d035-3dc9-829015eabb27', 'power_backup'), ('680bac63-b856-d035-3dc9-829015eabb27', 'ro_water'), ('680bac63-b856-d035-3dc9-829015eabb27', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('680bac63-b856-d035-3dc9-829015eabb27', 'demo/room-study.webp', 0, true, 'Sample picture'), ('680bac63-b856-d035-3dc9-829015eabb27', 'demo/room-single.webp', 1, false, 'Sample picture'), ('680bac63-b856-d035-3dc9-829015eabb27', 'demo/room-double.webp', 2, false, 'Sample picture'), ('680bac63-b856-d035-3dc9-829015eabb27', 'demo/building-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('680bac63-b856-d035-3dc9-829015eabb27', '9000000024', '9000000024', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', null, 'Sharma Niwas Rooms', 'room', 'Independent room in a family house on Silver Jubilee Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Silver Jubilee Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'silver-jubilee-road'), 27.61244, 75.13792, 'any', 'furnished',
  null, 'both', 'long', 8, 7000, 500, 9, 'As per sub-meter, ₹9/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '35 days', now() - interval '35 days', 642, 9);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'single', 7000, 7000, 2, 2, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'attached_bathroom'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'cctv'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'geyser'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'housekeeping'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'power_backup'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'ro_water'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'study_table'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'demo/room-study.webp', 0, true, 'Sample picture'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'demo/room-double.webp', 1, false, 'Sample picture'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'demo/building-1.webp', 2, false, 'Sample picture'), ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', 'demo/room-single.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('1ee34dc4-3b04-8a8b-405b-fdc94e7ed827', '9000000025', '9000000025', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', null, 'Bajaj Road Single Rooms', 'room', 'Independent room in a family house on Sanwali Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60252, 75.15494, 'any', 'furnished',
  null, 'both', 'both', 20, 5300, 300, 10, 'As per sub-meter, ₹10/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Near the temple and the vegetable market', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '17 days', now() - interval '17 days', 537, 38);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'single', 8800, 8800, 7, 3, false, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'double', 5300, 5300, 12, 0, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'attached_bathroom'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'cctv'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'fridge'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'housekeeping'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'laundry'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'parking'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'power_backup'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'ro_water'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'demo/room-double.webp', 0, true, 'Sample picture'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'demo/room-study.webp', 1, false, 'Sample picture'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'demo/room-single.webp', 2, false, 'Sample picture'), ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', 'demo/building-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('7daa39f0-c0b6-fce2-de53-790aa34b6cf6', '9000000026', '9000000026', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', null, 'Station View Rooms', 'room', 'Independent room in a family house on Nawalgarh Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Nawalgarh Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'nawalgarh-road'), 27.62348, 75.16159, 'any', 'furnished',
  null, 'both', 'both', 12, 3100, 200, 10, 'As per sub-meter, ₹10/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '102 days', now() - interval '102 days', 443, 21);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'single', 7000, 7000, 8, 0, false, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'double', 3100, 3100, 10, 5, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'attached_bathroom'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'cctv'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'geyser'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'laundry'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'parking'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'power_backup'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'ro_water'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'study_table'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'demo/room-single.webp', 0, true, 'Sample picture'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'demo/room-study.webp', 1, false, 'Sample picture'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'demo/room-double.webp', 2, false, 'Sample picture'), ('85c7504b-c693-da11-39c6-a1ca9e50aa42', 'demo/building-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('85c7504b-c693-da11-39c6-a1ca9e50aa42', '9000000027', '9000000027', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', null, 'Quiet Corner Rooms', 'room', 'Independent room in a family house on Radhakishanpura. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Radhakishanpura, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'radhakishanpura'), 27.61460, 75.14354, 'any', 'furnished',
  null, 'both', 'both', 16, 4900, 0, 10, 'As per sub-meter, ₹10/unit', true, 2500, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Opposite a petrol pump; ATMs nearby', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '90 days', now() - interval '90 days', 701, 16);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'single', 7700, 7700, 7, 1, false, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'double', 4900, 4900, 14, 0, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'attached_bathroom'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'cctv'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'food'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'geyser'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'laundry'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'parking'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'power_backup'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'ro_water'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'study_table'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'demo/building-1.webp', 0, true, 'Sample picture'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'demo/room-double.webp', 1, false, 'Sample picture'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'demo/room-single.webp', 2, false, 'Sample picture'), ('aff8754d-1238-d630-743b-65a2dc0f2fcf', 'demo/room-study.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('aff8754d-1238-d630-743b-65a2dc0f2fcf', '9000000028', '9000000028', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', null, 'Agarwal Bhawan Rooms', 'room', 'Independent room in a family house on Sanwali Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60739, 75.15530, 'any', 'furnished',
  null, 'both', 'long', 9, 8000, 0, 8, 'As per sub-meter, ₹8/unit', true, 2500, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, 'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30', 'Near the main market and bus stand', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '89 days', now() - interval '89 days', 118, 47);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'single', 8000, 8000, 2, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'attached_bathroom'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'food'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'fridge'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'geyser'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'laundry'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'power_backup'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'ro_water'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'demo/room-double.webp', 0, true, 'Sample picture'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'demo/building-1.webp', 1, false, 'Sample picture'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'demo/room-single.webp', 2, false, 'Sample picture'), ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', 'demo/room-study.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('f1533ae8-670a-cc5c-b321-bf214dd8eb85', '9000000029', '9000000029', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('7135f221-a6c9-537f-84da-d06a7872bdeb', null, 'Study Nest Rooms', 'room', 'Independent room in a family house on Railway Station area. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Railway Station area, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'railway-station'), 27.60800, 75.13295, 'any', 'furnished',
  null, 'both', 'long', 8, 4500, 300, 10, 'As per sub-meter, ₹10/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Opposite a petrol pump; ATMs nearby', current_date + 30, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '23 days', now() - interval '23 days', 701, 60);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'single', 4500, 4500, 6, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'attached_bathroom'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'cctv'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'geyser'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'power_backup'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'ro_water'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'study_table'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'demo/room-double.webp', 0, true, 'Sample picture'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'demo/room-single.webp', 1, false, 'Sample picture'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'demo/room-study.webp', 2, false, 'Sample picture'), ('7135f221-a6c9-537f-84da-d06a7872bdeb', 'demo/building-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('7135f221-a6c9-537f-84da-d06a7872bdeb', '9000000030', '9000000030', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('6778043b-c5c5-b37a-f85e-06a11dad09b2', null, 'Pareek Rooms', 'room', 'Independent room in a family house on Railway Station area. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Railway Station area, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'railway-station'), 27.60545, 75.13368, 'any', 'furnished',
  null, 'both', 'both', 6, 8000, 300, 9, 'As per sub-meter, ₹9/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Near the main market and bus stand', current_date + 30, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '42 days', now() - interval '42 days', 178, 42);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'single', 8000, 8000, 5, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'attached_bathroom'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'cctv'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'power_backup'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'ro_water'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'demo/room-double.webp', 0, true, 'Sample picture'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'demo/room-study.webp', 1, false, 'Sample picture'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'demo/room-single.webp', 2, false, 'Sample picture'), ('6778043b-c5c5-b37a-f85e-06a11dad09b2', 'demo/building-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('6778043b-c5c5-b37a-f85e-06a11dad09b2', '9000000031', '9000000031', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('17dc8eff-6872-13f9-8d60-593603802b70', null, 'Silver Jubilee Rooms', 'room', 'Independent room in a family house on Fatehpur Road. Separate entrance, good light and ventilation, close to shops and auto stand.', 'Near Fatehpur Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'fatehpur-road'), 27.62860, 75.12601, 'any', 'furnished',
  null, 'both', 'long', 12, 4600, 300, 9, 'As per sub-meter, ₹9/unit', false, null, 0,
  'Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.', null, null, null, 'Near the temple and the vegetable market', current_date, 1, null,
  'Demo owner', 'approved', false, true, now() - interval '71 days', now() - interval '71 days', 846, 27);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('17dc8eff-6872-13f9-8d60-593603802b70', 'single', 7400, 7400, 8, 3, false, true);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('17dc8eff-6872-13f9-8d60-593603802b70', 'double', 4600, 4600, 16, 2, false, false);
insert into public.property_amenities (property_id, amenity_id) values ('17dc8eff-6872-13f9-8d60-593603802b70', 'attached_bathroom'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'fridge'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'geyser'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'laundry'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'power_backup'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'ro_water'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'study_table'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('17dc8eff-6872-13f9-8d60-593603802b70', 'demo/building-1.webp', 0, true, 'Sample picture'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'demo/room-double.webp', 1, false, 'Sample picture'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'demo/room-study.webp', 2, false, 'Sample picture'), ('17dc8eff-6872-13f9-8d60-593603802b70', 'demo/room-single.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('17dc8eff-6872-13f9-8d60-593603802b70', '9000000032', '9000000032', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('e11b868d-bf0d-073d-821c-13369970cf60', null, 'Shiv Colony 1BHK', 'flat', 'Self-contained flat on Sanwali Road with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.', 'Near Sanwali Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'sanwali-road'), 27.60794, 75.15630, 'any', 'unfurnished',
  1, 'both', 'long', 8, 26000, 200, 8, 'As per sub-meter, ₹8/unit', false, null, 0,
  'Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.', null, null, null, 'Near the temple and the vegetable market', current_date, 11, null,
  'Demo owner', 'approved', false, true, now() - interval '118 days', now() - interval '118 days', 379, 0);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('e11b868d-bf0d-073d-821c-13369970cf60', 'entire', 13000, 26000, 1, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('e11b868d-bf0d-073d-821c-13369970cf60', 'attached_bathroom'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'cctv'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'parking'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'power_backup'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'ro_water'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'study_table'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('e11b868d-bf0d-073d-821c-13369970cf60', 'demo/flat-kitchen.webp', 0, true, 'Sample picture'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'demo/building-2.webp', 1, false, 'Sample picture'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'demo/flat-1.webp', 2, false, 'Sample picture'), ('e11b868d-bf0d-073d-821c-13369970cf60', 'demo/flat-living.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('e11b868d-bf0d-073d-821c-13369970cf60', '9000000033', '9000000033', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', null, 'Nawalgarh Road 2BHK Flat', 'flat', 'Self-contained flat on Bajaj Road with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.', 'Near Bajaj Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'bajaj-road'), 27.61791, 75.14621, 'any', 'furnished',
  2, 'both', 'long', 4, 25000, 200, 8, 'As per sub-meter, ₹8/unit', false, null, 0,
  'Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.', null, null, null, 'Near the main market and bus stand', current_date + 30, 11, null,
  'Demo owner', 'approved', false, true, now() - interval '45 days', now() - interval '45 days', 784, 33);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'entire', 12500, 25000, 1, 0, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'attached_bathroom'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'geyser'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'laundry'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'power_backup'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'ro_water'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'study_table'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'demo/flat-1.webp', 0, true, 'Sample picture'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'demo/flat-kitchen.webp', 1, false, 'Sample picture'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'demo/building-2.webp', 2, false, 'Sample picture'), ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', 'demo/flat-living.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('8b1e3b9d-c34b-9fbb-8d4a-75b8551ac8ea', '9000000034', '9000000034', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', null, 'Jaipur Road Family Flat', 'flat', 'Self-contained flat on Radhakishanpura with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.', 'Near Radhakishanpura, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'radhakishanpura'), 27.61464, 75.14257, 'any', 'semi',
  2, 'both', 'long', 8, 18000, 300, 9, 'As per sub-meter, ₹9/unit', false, null, 0,
  'Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.', null, null, null, 'Near the temple and the vegetable market', current_date, 11, null,
  'Demo owner', 'approved', false, true, now() - interval '20 days', now() - interval '20 days', 815, 60);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'entire', 9000, 18000, 1, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'attached_bathroom'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'cctv'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'housekeeping'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'laundry'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'power_backup'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'ro_water'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'study_table');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'demo/flat-living.webp', 0, true, 'Sample picture'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'demo/flat-kitchen.webp', 1, false, 'Sample picture'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'demo/building-2.webp', 2, false, 'Sample picture'), ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', 'demo/flat-1.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('2051acef-097a-1e10-f6fe-bc0e7ecddbaf', '9000000035', '9000000035', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', null, 'Green Park 2BHK', 'flat', 'Self-contained flat on Fatehpur Road with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.', 'Near Fatehpur Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'fatehpur-road'), 27.62972, 75.12866, 'any', 'furnished',
  2, 'both', 'long', 7, 15000, 0, 8, 'As per sub-meter, ₹8/unit', false, null, 0,
  'Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.', null, null, null, 'Near the main market and bus stand', current_date, 11, null,
  'Demo owner', 'approved', false, true, now() - interval '11 days', now() - interval '11 days', 473, 42);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'entire', 7500, 15000, 1, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'attached_bathroom'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'cctv'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'geyser'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'parking'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'power_backup'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'ro_water'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'demo/flat-1.webp', 0, true, 'Sample picture'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'demo/flat-kitchen.webp', 1, false, 'Sample picture'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'demo/flat-living.webp', 2, false, 'Sample picture'), ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', 'demo/building-2.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('aca2b148-da33-0aa1-541c-dfcdda0d4a5f', '9000000036', '9000000036', true);

insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ('0bc61066-0769-165f-e746-ccb94ca9cf07', null, 'Piprali Heights 1BHK', 'flat', 'Self-contained flat on Fatehpur Road with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.', 'Near Fatehpur Road, Sikar, Rajasthan 332001',
  (select id from public.locations where slug = 'fatehpur-road'), 27.62504, 75.12853, 'any', 'semi',
  1, 'both', 'long', 8, 27000, 300, 9, 'As per sub-meter, ₹9/unit', false, null, 0,
  'Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.', null, null, null, 'Near the main market and bus stand', current_date, 11, null,
  'Demo owner', 'approved', false, true, now() - interval '89 days', now() - interval '89 days', 460, 7);
insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'entire', 13500, 27000, 1, 1, false, true);
insert into public.property_amenities (property_id, amenity_id) values ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'attached_bathroom'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'geyser'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'housekeeping'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'power_backup'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'ro_water'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'study_table'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'wifi');
insert into public.property_images (property_id, path, sort, is_cover, caption) values ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'demo/flat-1.webp', 0, true, 'Sample picture'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'demo/flat-living.webp', 1, false, 'Sample picture'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'demo/building-2.webp', 2, false, 'Sample picture'), ('0bc61066-0769-165f-e746-ccb94ca9cf07', 'demo/flat-kitchen.webp', 3, false, 'Sample picture');
insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ('0bc61066-0769-165f-e746-ccb94ca9cf07', '9000000037', '9000000037', true);

select set_config('app.trusted', 'off', false);
