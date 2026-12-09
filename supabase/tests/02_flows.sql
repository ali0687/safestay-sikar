-- TEST ONLY: run after 01 (users exist). Each block asserts a rule.
\set ON_ERROR_STOP 1
\set S '00000000-0000-0000-0000-00000000000a'
\set O '00000000-0000-0000-0000-00000000000b'
\set A '00000000-0000-0000-0000-00000000000c'

create or replace function public.t_as(u text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', u, false); end $$;
grant execute on function public.t_as(text) to anon, authenticated;

-- ----- search as anonymous
set role anon;
do $$ declare n int; begin
  select count(*) into n from search_properties('{"category":["hostel"],"gender":"girls"}');
  assert n > 0, 'girls hostels found';
  select count(*) into n from search_properties('{"rentMax":3000}');
  assert n > 0, 'budget search';
  select count(*) into n from search_properties('{"amenities":["wifi","cctv"],"availableNow":true}');
  raise notice 'wifi+cctv available: %', n;
  select count(*) into n from search_properties('{"q":"balaji"}');
  assert n = 1, 'name search';
  select count(*) into n from search_properties('{"q":"Bajaj Road"}');
  assert n >= 1, 'locality search';
  select count(*) into n from search_properties(jsonb_build_object('coachingId', (select id from coaching_centres where slug='clc-sikar'), 'maxKm', 1.5, 'sort', 'distance'));
  raise notice 'within 1.5 km of CLC: %', n;
end $$;
do $$ begin perform reveal_contact((select id from properties limit 1)); raise exception 'anon reveal should fail';
exception when others then if sqlerrm not like 'Please log in%' then raise; end if; end $$;

-- ----- student
reset role; select t_as(:'S'); set role authenticated;
do $$ declare c jsonb; pid uuid; n int; begin
  select id into pid from properties where name = 'Royal Girls PG';
  c := reveal_contact(pid);
  assert c->>'phone' like '90000%', 'student gets demo number';
  assert (c->>'isDemo')::boolean, 'flagged demo';
  insert into favourites (user_id, property_id) values (auth.uid(), pid);
  insert into property_visits (property_id, student_id, visit_date, time_slot, name, phone) values (pid, auth.uid(), current_date + 2, '11-13', 'Stu', '9876543210');
  select count(*) into n from enquiries; assert n = 1, 'student sees own enquiry';
end $$;
do $$ begin insert into properties (name, category) values ('Hack', 'pg'); raise exception 'student must not create listings';
exception when insufficient_privilege then null; when others then if sqlerrm not like '%row-level security%' then raise; end if; end $$;
do $$ begin update profiles set is_blocked = true where id = auth.uid(); assert not (select is_blocked from profiles where id = auth.uid()), 'cannot self-block flag'; end $$;
do $$ begin update properties set name = 'x'; assert (select count(*) from properties where name = 'x') = 0, 'cannot edit others'; end $$;

-- ----- owner creates a listing
reset role; select t_as(:'O'); set role authenticated;
do $$ declare pid uuid; begin
  insert into properties (name, category, address, location_id, lat, lng, status, is_verified, views_count)
  values ('Test Owner Hostel', 'hostel', 'Piprali Road', (select id from locations where slug = 'piprali-road'), 27.62, 75.15, 'approved', true, 999)
  returning id into pid;
  assert (select status from properties where id = pid) = 'draft', 'insert forced to draft';
  assert not (select is_verified from properties where id = pid), 'cannot self verify';
  begin perform submit_property(pid); raise exception 'should need rooms/photos';
  exception when others then if sqlerrm not like 'Please add:%' then raise; end if; end;
  insert into room_types (property_id, sharing, rent, deposit, total_beds, available_beds) values (pid, 'double', 4000, 4000, 10, 4);
  insert into property_images (property_id, path, is_cover) values (pid, auth.uid() || '/a.jpg', true);
  insert into property_contacts (property_id, phone, whatsapp) values (pid, '9123456789', '9123456789');
  insert into property_amenities values (pid, 'wifi');
  assert (select rent_min from properties where id = pid) = 4000, 'rent synced';
  assert (select available_beds from properties where id = pid) = 4, 'beds synced';
  perform submit_property(pid);
  assert (select status from properties where id = pid) = 'pending', 'submitted';
end $$;

-- ----- anon cannot see pending listing; student cannot either
reset role; select t_as(''); set role anon;
do $$ begin assert (select count(*) from properties where name = 'Test Owner Hostel') = 0, 'pending hidden'; end $$;

-- ----- admin approves
reset role; select t_as(:'A'); set role authenticated;
do $$ declare pid uuid; s jsonb; begin
  select id into pid from properties where name = 'Test Owner Hostel';
  perform admin_set_property_status(pid, 'approved', null);
  perform admin_verify_property(pid, true, 'Visited');
  s := admin_stats();
  assert (s->>'activeProperties')::int = 38, 'stats';
  begin perform admin_verify_property((select id from properties where is_demo limit 1), true); raise exception 'demo verify must fail';
  exception when others then if sqlerrm not like 'Demo listings%' then raise; end if; end;
end $$;

-- ----- student books, owner accepts, student confirms
reset role; select t_as(:'S'); set role authenticated;
do $$ declare pid uuid; rid uuid; b bookings; begin
  select id into pid from properties where name = 'Test Owner Hostel';
  select id into rid from room_types where property_id = pid;
  insert into bookings (property_id, room_type_id, student_id, move_in_date, duration_months, name, phone, rent, deposit, status)
  values (pid, rid, auth.uid(), current_date + 7, 6, 'Stu', '9876543210', 1, 1, 'confirmed') returning * into b;
  assert b.status = 'pending' and b.rent = 4000, 'server sets rent and status';
  begin perform booking_action(b.id, 'accept'); raise exception 'student cannot accept';
  exception when others then if sqlerrm not like 'This action is not possible%' then raise; end if; end;
  perform reveal_contact(pid);
end $$;
reset role; select t_as(:'O'); set role authenticated;
do $$ declare b bookings; d jsonb; begin
  select * into b from bookings limit 1;
  b := booking_action(b.id, 'accept', 'Welcome');
  assert b.status = 'accepted';
  d := owner_dashboard();
  assert (d->>'enquiries')::int = 1 and (d->>'contactClicks')::int = 1, 'owner sees reveal: ' || d::text;
  assert (select count(*) from notifications where user_id = auth.uid()) >= 2, 'owner notified';
  -- owner cannot read student profile directly
  assert (select count(*) from profiles) = 1, 'owner sees only own profile';
end $$;
reset role; select t_as(:'S'); set role authenticated;
do $$ declare b bookings; begin
  select * into b from bookings limit 1;
  b := booking_action(b.id, 'confirm');
  assert b.status = 'confirmed';
  assert (select available_beds from properties where id = b.property_id) = 3, 'bed reserved';
  assert (select count(*) from booking_status_history where booking_id = b.id) = 3, 'history';
  insert into reviews (property_id, user_id, rating, comment) values (b.property_id, auth.uid(), 5, 'Clean and quiet');
end $$;
do $$ begin insert into reviews (property_id, user_id, rating) values ((select id from properties where is_demo limit 1), auth.uid(), 1); raise exception 'review without stay must fail';
exception when others then if sqlerrm not like 'You can review%' then raise; end if; end $$;
do $$ begin insert into reports (property_id, reason, details) values ((select id from properties where is_demo limit 1), 'asked_advance_payment', 'Asked for UPI before visit'); end $$;

-- ----- owner edits name of approved listing -> back to pending, badge removed
reset role; select t_as(:'O'); set role authenticated;
do $$ declare pid uuid; begin
  select id into pid from properties where name = 'Test Owner Hostel';
  update properties set status = 'paused' where id = pid;
  assert (select status from properties where id = pid) = 'paused', 'pause allowed';
  update properties set name = 'Test Owner Hostel Renamed' where id = pid;
  assert (select status from properties where id = pid) = 'pending' and not (select is_verified from properties where id = pid), 're-review';
end $$;

-- ----- admin blocks owner -> listings suspended; blocked owner cannot act
reset role; select t_as(:'A'); set role authenticated;
do $$ begin
  perform admin_block_user('00000000-0000-0000-0000-00000000000b', true, 'test');
  assert (select status from properties where owner_id = '00000000-0000-0000-0000-00000000000b' limit 1) = 'suspended';
  assert (select count(*) from admin_activity_logs) = 3, 'logged';
  assert (select count(*) from reports) = 1;
end $$;
reset role; select t_as(:'O'); set role authenticated;
do $$ begin perform become_owner(); raise exception 'blocked must fail';
exception when others then if sqlerrm not like 'Your account is blocked%' then raise; end if; end $$;
reset role;
select 'ALL TESTS PASSED' as result;
