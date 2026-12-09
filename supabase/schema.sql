-- SafeStay Sikar database. Paste into Supabase > SQL Editor > New query > Run.

create table if not exists hostels (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  gender text not null check (gender in ('girls','boys')),
  area text not null,
  address text not null default '',
  lat double precision not null,
  lng double precision not null,
  price_per_month integer not null,
  mess_included boolean not null default true,
  veg_only boolean not null default false,
  beds_vacant integer not null default 0,
  room_types text[] not null default '{}',
  amenities text[] not null default '{}',
  female_warden boolean not null default false,
  warden_on_site boolean not null default false,
  cctv boolean not null default false,
  biometric_gate boolean not null default false,
  in_time text,                    -- '20:00'
  staff_police_verified boolean not null default false,
  fire_safety boolean not null default false,
  on_main_road boolean not null default false,
  street_lit boolean not null default false,
  hospital_km numeric,
  police_km numeric,
  verified_on date,                -- date our team visited
  phone text,
  photos text[] not null default '{}',
  published boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists visit_requests (
  id bigint generated always as identity primary key,
  hostel_id uuid references hostels(id) on delete set null,
  name text not null check (char_length(name) between 1 and 80),
  phone text not null check (phone ~ '^[6-9][0-9]{9}$'),
  visit_date date not null,
  for_whom text not null check (for_whom in ('self','child')),
  status text not null default 'new',
  created_at timestamptz not null default now()
);

create table if not exists owner_applications (
  id bigint generated always as identity primary key,
  owner_name text not null check (char_length(owner_name) between 1 and 80),
  phone text not null check (phone ~ '^[6-9][0-9]{9}$'),
  hostel_name text not null check (char_length(hostel_name) between 1 and 120),
  area text not null,
  gender text not null check (gender in ('girls','boys')),
  beds integer not null default 0,
  notes text not null default '' check (char_length(notes) <= 1000),
  status text not null default 'new',
  created_at timestamptz not null default now()
);

-- Row level security: the public app can only READ published hostels and
-- ADD requests. Nobody can read other people's phone numbers from the app.
-- You manage everything from the Supabase dashboard (Table Editor).
alter table hostels enable row level security;
alter table visit_requests enable row level security;
alter table owner_applications enable row level security;

drop policy if exists "read published hostels" on hostels;
create policy "read published hostels" on hostels for select to anon using (published);

drop policy if exists "anyone can request a visit" on visit_requests;
create policy "anyone can request a visit" on visit_requests for insert to anon with check (status = 'new');

drop policy if exists "anyone can apply as owner" on owner_applications;
create policy "anyone can apply as owner" on owner_applications for insert to anon with check (status = 'new');
