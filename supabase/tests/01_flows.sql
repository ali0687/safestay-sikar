-- TEST ONLY: end-to-end checks of the rules, on the local stub database.
\set ON_ERROR_STOP 1
select count(*) filter (where possible_duplicate_of is not null) as dup_flags from properties;

-- Users: a student, an owner, an admin
insert into auth.users (id, email, raw_user_meta_data) values
 ('00000000-0000-0000-0000-00000000000a', 's@test', '{"role":"student","full_name":"Stu"}'),
 ('00000000-0000-0000-0000-00000000000b', 'o@test', '{"role":"owner","full_name":"Own"}'),
 ('00000000-0000-0000-0000-00000000000c', 'a@test', '{"role":"admin","full_name":"Adm"}');
select user_id, role from user_roles order by 1;  -- admin request must become student
insert into user_roles values ('00000000-0000-0000-0000-00000000000c', 'admin');

create or replace function pg_temp.as_user(u text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', u, false); perform set_config('request.jwt.claim.role', 'authenticated', false); end $$;

-- ===== Anonymous =====
set role anon;
select count(*) as anon_sees from properties;
do $$ begin perform count(*) from property_contacts; raise exception $e$anon read contacts$e$; exception when insufficient_privilege then null; end $$;
