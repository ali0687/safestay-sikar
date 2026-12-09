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
