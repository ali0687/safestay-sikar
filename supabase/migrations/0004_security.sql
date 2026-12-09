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
