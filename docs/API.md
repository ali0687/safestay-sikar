# API

The app talks to Supabase only. Call functions with `supabase.rpc(name, args)`.
All functions raise an error with a readable message on failure.
"Login" means an authenticated user; "admin" means the `admin` role.

## Search and listings (public)

| Function | Args | Returns |
| --- | --- | --- |
| `search_properties` | `p jsonb`: `q`, `category[]`, `gender`, `sharing[]`, `rentMin`, `rentMax`, `amenities[]`, `furnishing[]`, `bhk`, `depositMax`, `availableNow`, `verifiedOnly`, `food`, `coachingId`, `locationId`, `maxKm`, `lat`, `lng`, `term`, `featuredOnly`, `ids[]`, `sort` (`recommended`, `price_asc`, `price_desc`, `recent`, `popular`, `distance`), `limit`, `offset` | Card rows (id, name, category, gender, locality, rent_min, cover image, is_verified, is_featured, is_demo, rating, distance_km…) each with `total_count` |
| `nearby_coaching` | `p_property` | Coaching centres with distance in km |
| `record_view` | `p_property` | Increments the view counter |
| `property_owner_meta` | `p_property` | Owner's verification state and response info, no contact details |

Tables read directly (RLS-filtered): `locations`, `coaching_centres`, `amenities`,
`properties` + `room_types`, `property_images`, `property_amenities`, `reviews`
(published), `content_pages`, public `app_settings`.

## Contact and requests (login)

| Function | Args | Notes |
| --- | --- | --- |
| `reveal_contact` | `p_property` | Returns `{phone, whatsapp, isDemo}`. Logs an enquiry. 40 per user per day. |
| `log_contact_click` | `p_property, p_type` (`call`, `whatsapp`) | Analytics for the owner |
| `send_enquiry` | `p_property, p_message` | Message to owner, notifies them |
| insert `property_visits` | `property_id, visit_date, time_slot, name, phone, note` | Trigger validates date/slot and sets owner |
| insert `bookings` | `property_id, room_type_id, move_in_date, duration_months, name, phone, …` | Trigger sets owner, rent, status |
| `visit_action` | `p_visit, p_action` (`accept`, `reject`, `complete`, `cancel`), `p_note` | Owner or student depending on action |
| `booking_action` | `p_booking, p_action, p_note, p_room` | Owner: `accept`, `reject`, `schedule_visit`, `suggest_room`, `mark_unavailable`, `complete`. Student: `confirm` (reserves a bed), `cancel`, `accept_suggestion` |
| insert `reviews` | `property_id, rating, comment` | Only after a confirmed/completed booking or a completed visit |
| insert `reports` | `property_id, reason, details` | Rate-limited, notifies admins |
| `delete_my_account` | | Deletes the user and their data |
| `my_roles` | | `['student', 'owner', …]` |

## Owner (login, owner role)

| Function | Args | Notes |
| --- | --- | --- |
| `become_owner` | | Adds the owner role and an owner profile |
| `submit_owner_verification` | `p_id_type, p_id_doc_path, p_property_doc_path` | Paths in the private `owner-docs` bucket |
| `submit_property` | `p_property` | Checks completeness (photos, rooms, contact, location) and sets `pending` |
| `mark_property_full` | `p_property` | Sets all beds to 0 |
| `owner_dashboard` | | Counts of listings, views, enquiries, visits, bookings |

Owners write their own `properties`, `property_contacts`, `room_types`,
`property_amenities`, `property_images`, `property_videos` directly (RLS + guards).

## Admin

| Function | Args |
| --- | --- |
| `admin_stats` | — returns KPIs, enquiries by day, listings by category and area |
| `admin_set_property_status` | `p_property, p_status, p_note` |
| `admin_verify_property` | `p_property, p_verified, p_note` (refuses demo or unapproved) |
| `admin_set_featured` | `p_property, p_until` (null removes) |
| `admin_verify_owner` | `p_user, p_status, p_note` |
| `admin_block_user` | `p_user, p_blocked, p_note` |
| `admin_set_role` | `p_user, p_role, p_grant` |
| `admin_resolve_report` | `p_report, p_status, p_note` |
| `admin_set_review_status` | `p_review, p_status` (`published`, `hidden`) |
| `admin_announce` | `p_title, p_body, p_audience` (`all`, `student`, `owner`) — returns count |

Every admin function writes to `admin_activity_logs`.

## Storage

| Bucket | Access | Path |
| --- | --- | --- |
| `property-media` | public read; owner writes | `<uid>/<property id>/<file>.webp` |
| `owner-docs` | private; owner and admin read | `<uid>/<file>` |
