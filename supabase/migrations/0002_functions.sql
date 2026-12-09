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
