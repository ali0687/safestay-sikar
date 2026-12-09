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
