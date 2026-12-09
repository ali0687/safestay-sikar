"""Generates supabase/seed.sql: reference data and 37 clearly-labelled DEMO listings.
Run: python3 scripts/generate_seed.py  (deterministic)"""
import json, random, uuid
random.seed(42)

def q(s):
    return "null" if s is None else "'" + str(s).replace("'", "''") + "'"

# Approximate coordinates around Sikar city centre (27.6094, 75.1399).
# Check each on Google Maps before launch.
LOCS = [
  ("piprali-road", "Piprali Road", "पिपराली रोड", 27.6235, 75.1525, True),
  ("nawalgarh-road", "Nawalgarh Road", "नवलगढ़ रोड", 27.6205, 75.1610, True),
  ("bajaj-road", "Bajaj Road", "बजाज रोड", 27.6150, 75.1480, True),
  ("sanwali-road", "Sanwali Road", "सांवली रोड", 27.6040, 75.1530, True),
  ("railway-station", "Railway Station area", "रेलवे स्टेशन क्षेत्र", 27.6080, 75.1330, True),
  ("jaipur-road", "Jaipur Road", "जयपुर रोड", 27.5990, 75.1560, False),
  ("radhakishanpura", "Radhakishanpura", "राधाकिशनपुरा", 27.6150, 75.1440, False),
  ("silver-jubilee-road", "Silver Jubilee Road", "सिल्वर जुबली रोड", 27.6120, 75.1400, False),
  ("fatehpur-road", "Fatehpur Road", "फतेहपुर रोड", 27.6260, 75.1300, False),
  ("shiv-colony", "Shiv Colony", "शिव कॉलोनी", 27.6180, 75.1560, False),
]
# Sample searchable records only. No partnership is implied. Coordinates approximate.
COACHING = [
  ("sikar-coaching-hub", "Sikar Coaching Hub (Piprali Road)", "piprali-road", 27.6240, 75.1535),
  ("clc-sikar", "CLC Sikar", "piprali-road", 27.6228, 75.1510),
  ("matrix-academy", "Matrix Academy", "piprali-road", 27.6252, 75.1548),
  ("gurukripa", "Gurukripa Career Institute", "nawalgarh-road", 27.6210, 75.1622),
  ("prince-academy", "Prince Academy", "nawalgarh-road", 27.6198, 75.1598),
  ("other-coaching", "Other coaching centres (Bajaj Road)", "bajaj-road", 27.6155, 75.1490),
]
AMEN = [
  ("food", "Food included", "खाना शामिल", "utensils"), ("wifi", "Wi-Fi", "वाई-फ़ाई", "wifi"),
  ("ac", "AC", "एसी", "snowflake"), ("attached_bathroom", "Attached bathroom", "अटैच्ड बाथरूम", "bath"),
  ("laundry", "Laundry", "लॉन्ड्री", "shirt"), ("parking", "Parking", "पार्किंग", "car"),
  ("cctv", "CCTV", "सीसीटीवी", "cctv"), ("power_backup", "Power backup", "पावर बैकअप", "zap"),
  ("ro_water", "RO water", "आरओ पानी", "droplet"), ("study_table", "Study table", "स्टडी टेबल", "book"),
  ("housekeeping", "Housekeeping", "हाउसकीपिंग", "sparkles"), ("geyser", "Geyser", "गीज़र", "flame"),
  ("warden", "Warden on site", "वार्डन मौजूद", "shield"), ("biometric", "Biometric entry", "बायोमेट्रिक एंट्री", "fingerprint"),
  ("library", "Library / study hall", "लाइब्रेरी", "library"), ("fridge", "Fridge", "फ्रिज", "box"),
]

HOSTELS = ["Shree Balaji Boys Hostel", "Student Paradise Hostel", "Success Point Hostel", "Saraswati Girls Hostel",
           "Shyam Boys Hostel", "Vidya Vihar Girls Hostel", "Aarohi Girls Hostel", "Toppers Den Hostel",
           "Shekhawati Boys Hostel", "Gyan Ganga Girls Hostel", "Navodaya Boys Hostel", "Kalpana Girls Hostel"]
PGS = ["Royal Girls PG", "Sunrise PG", "Matrix Residency", "Scholar's Home", "Sikar Student Living",
       "Comfort Zone PG", "Green Leaf PG", "Krishna Girls PG", "Elite Boys PG", "Harmony PG"]
ROOMS = ["Dream Stay Rooms", "Shyam Residency", "Sharma Niwas Rooms", "Bajaj Road Single Rooms", "Station View Rooms",
         "Quiet Corner Rooms", "Agarwal Bhawan Rooms", "Study Nest Rooms", "Pareek Rooms", "Silver Jubilee Rooms"]
FLATS = ["Shiv Colony 1BHK", "Nawalgarh Road 2BHK Flat", "Jaipur Road Family Flat", "Green Park 2BHK", "Piprali Heights 1BHK"]

IMGS = {"hostel": ["hostel-1", "hostel-2", "hostel-3", "room-bunk", "mess"],
        "pg": ["pg-1", "pg-2", "room-double", "room-single", "mess"],
        "room": ["room-single", "room-double", "room-study", "building-1"],
        "flat": ["flat-1", "flat-living", "flat-kitchen", "building-2"]}

RULES = {
  "hostel": "No visitors in rooms after 8 PM. Silence hours 10 PM to 6 AM for self-study. No smoking or alcohol. Inform the warden before night outs.",
  "pg": "Guests allowed in the common area till 8 PM. No smoking or alcohol. Keep the room clean. One month notice before leaving.",
  "room": "Family house: keep noise low after 10 PM. No smoking. Electricity by sub-meter. One month notice.",
  "flat": "Bachelors and families welcome. No subletting. 11-month agreement. Electricity and water by meter.",
}
DESC = {
  "hostel": "{name} is a student hostel on {loc}, a short walk from the coaching area. Rooms are cleaned daily and the mess serves home-style vegetarian food. A quiet study hall stays open till late.",
  "pg": "{name} offers furnished rooms with food on {loc}. Good for students and young professionals who want home-cooked meals and a calm place to study.",
  "room": "Independent room in a family house on {loc}. Separate entrance, good light and ventilation, close to shops and auto stand.",
  "flat": "Self-contained flat on {loc} with kitchen, balcony and parking. Suitable for 2 to 4 students sharing, or a small family.",
}

def loc_by_slug(s):
    return next(l for l in LOCS if l[0] == s)

def make(name, cat, i):
    loc = random.choice(LOCS[:5] if cat in ("hostel", "pg") else LOCS)
    lat = loc[3] + random.uniform(-0.004, 0.004)
    lng = loc[4] + random.uniform(-0.004, 0.004)
    gender = "girls" if any(w in name for w in ["Girls", "Saraswati", "Aarohi", "Kalpana", "Gyan Ganga", "Vidya"]) else (
             "boys" if "Boys" in name or cat == "hostel" and random.random() < 0.5 else "any")
    if cat == "hostel":
        rooms = [("triple", random.randrange(2000, 3600, 100), False), ("double", random.randrange(3200, 5500, 100), False)]
        if random.random() < 0.5: rooms.append(("double", random.randrange(5500, 7500, 100), True))
        if random.random() < 0.4: rooms.append(("four", random.randrange(2000, 3000, 100), False))
        food = True
    elif cat == "pg":
        rooms = [("double", random.randrange(3500, 6500, 100), False), ("single", random.randrange(5500, 8000, 100), random.random() < 0.4)]
        if random.random() < 0.4: rooms.append(("triple", random.randrange(3500, 4500, 100), False))
        food = True
    elif cat == "room":
        rooms = [("single", random.randrange(4000, 9000, 100), random.random() < 0.3)]
        if random.random() < 0.4: rooms.append(("double", random.randrange(3000, 5500, 100), False))
        food = random.random() < 0.2
    else:
        rooms = [("entire", random.randrange(6000, 16000, 500), False)]
        food = False
    rt = []
    for sharing, rent, ac in rooms:
        beds = {"single": 1, "double": 2, "triple": 3, "four": 4, "entire": 1}[sharing] * random.randint(2 if sharing != "entire" else 1, 8 if sharing != "entire" else 1)
        avail = random.choice([0, 1, 2, 3, beds // 2]) if random.random() < 0.85 else 0
        rt.append(dict(sharing=sharing, rent=rent, ac=ac, beds=beds, avail=min(avail, beds),
                       deposit=rent if cat != "flat" else rent * 2, bath=sharing in ("single", "entire") or ac))
    am = {"ro_water", "power_backup"}
    if food: am.add("food")
    for a, p in [("wifi", .8), ("cctv", .75), ("laundry", .5), ("study_table", .85), ("geyser", .7), ("housekeeping", .5),
                 ("parking", .4), ("library", .35 if cat in ("hostel", "pg") else 0), ("fridge", .3)]:
        if random.random() < p: am.add(a)
    if cat == "hostel": am |= {"warden"}
    if cat in ("hostel", "pg") and random.random() < .4: am.add("biometric")
    if any(r["ac"] for r in rt): am.add("ac")
    if any(r["bath"] for r in rt): am.add("attached_bathroom")
    created = f"now() - interval '{random.randint(1, 120)} days'"
    return dict(id=str(uuid.UUID(int=random.getrandbits(128))), name=name, cat=cat, loc=loc, lat=lat, lng=lng,
                gender=gender, rooms=rt, food=food, am=sorted(am), created=created, i=i)

props = []
i = 0
for cat, names in [("hostel", HOSTELS), ("pg", PGS), ("room", ROOMS), ("flat", FLATS)]:
    for n in names:
        i += 1
        props.append(make(n, cat, i))

out = ["-- =====================================================================",
       "-- Reference data and DEMO listings. Every demo row has is_demo = true,",
       "-- demo phone numbers that the app never dials, and sample pictures.",
       "-- Delete them before launch:  delete from properties where is_demo;",
       "-- =====================================================================", ""]
out.append("insert into public.locations (slug, name, name_hi, lat, lng, is_popular, sort) values")
out.append(",\n".join(f"  ({q(s)}, {q(n)}, {q(h)}, {la}, {ln}, {str(p).lower()}, {k})" for k, (s, n, h, la, ln, p) in enumerate(LOCS)) + "\non conflict (slug) do nothing;\n")
out.append("insert into public.coaching_centres (slug, name, location_id, lat, lng, is_sample) values")
out.append(",\n".join(f"  ({q(s)}, {q(n)}, (select id from public.locations where slug = {q(l)}), {la}, {ln}, true)" for s, n, l, la, ln in COACHING) + "\non conflict (slug) do nothing;\n")
out.append("insert into public.amenities (id, label, label_hi, icon, sort) values")
out.append(",\n".join(f"  ({q(a)}, {q(l)}, {q(h)}, {q(ic)}, {k})" for k, (a, l, h, ic) in enumerate(AMEN)) + "\non conflict (id) do nothing;\n")

settings = {
  "payments_enabled": False, "payment_methods": ["Pay the owner directly after visiting"],
  "auth_methods": {"email_otp": True, "phone_otp": False, "google": False},
  "support_phone": None, "support_email": None, "city": "Sikar", "brokerage_default": 0,
  "booking_terms": "A booking request is not a confirmed booking. The owner must accept it, and you confirm it after. Visit the property before paying anything.",
}
out.append("insert into public.app_settings (key, value) values")
out.append(",\n".join(f"  ({q(k)}, {q(json.dumps(v))}::jsonb)" for k, v in settings.items()) + "\non conflict (key) do nothing;\n")

pages = [
  ("safety", "Stay safe while renting", "सुरक्षित रहें",
   "1. Always visit the property before paying anything.\n2. Never send money to someone you have not met, or to an account that is not the owner's.\n3. Ask for a written receipt for rent and deposit.\n4. Read the house rules, notice period and refund terms before you move in.\n5. We never ask for advance payment on behalf of owners. Report any listing that does.\n6. Report listings that look fake, are already rented, or ask for money before a visit."),
  ("booking-terms", "Booking terms and cancellation", "बुकिंग नियम",
   "A booking request is a request, not a confirmed booking. The owner reviews it and can accept, reject, ask you to visit first, or suggest another room. After the owner accepts, you confirm to reserve the bed. You can cancel before or after confirming from My bookings. Online payment is not available yet; pay the owner directly only after visiting, and ask for a receipt. Refunds of deposit are agreed between you and the owner; check the owner's terms before paying."),
  ("privacy", "Privacy policy", "गोपनीयता नीति",
   "[DRAFT — have this reviewed before launch]\nWe collect your name, phone or email, and the preferences you enter to help you find accommodation. Owners see the name and phone number you enter in a visit or booking request. Owner phone numbers are shown only to logged-in users who choose to view them, and each view is recorded. You can delete your account from Profile > Delete account, which removes your profile, favourites, requests and notifications."),
  ("terms", "Terms and conditions", "नियम और शर्तें",
   "[DRAFT — have this reviewed before launch]\nThe platform connects students with property owners. We do not own the listed properties and do not collect rent. Owners must list accurate details and may not charge brokerage through the platform. We may remove listings or block accounts that are fake, misleading or unsafe."),
  ("help", "Help and support", "सहायता",
   "Search by area or coaching centre, open a listing, and use View contact, Schedule a visit or Request booking. Track everything in My bookings. Owners: register as an owner, add your property in 8 steps and submit it for approval. For help, use the support contact shown below."),
]
out.append("insert into public.content_pages (slug, title, title_hi, body) values")
out.append(",\n".join(f"  ({q(s)}, {q(t)}, {q(th)}, {q(b)})" for s, t, th, b in pages) + "\non conflict (slug) do nothing;\n")

out.append("-- Demo listings (bypass the owner guards while seeding)")
out.append("select set_config('app.trusted', 'on', false);\n")
for p in props:
    loc = p["loc"]
    rent0 = min(r["rent"] for r in p["rooms"])
    dep = min(r["deposit"] for r in p["rooms"])
    entry = "'21:00'" if p["cat"] in ("hostel", "pg") else "null"
    food_t = "'Breakfast 7:30–9:00, Lunch 1:00–2:30, Dinner 8:00–9:30'" if p["food"] else "null"
    elec = "null" if p["cat"] in ("hostel",) else str(random.choice([8, 9, 10]))
    elec_note = "Included in rent" if p["cat"] == "hostel" else f"As per sub-meter, ₹{elec}/unit"
    food_charge = "null" if p["cat"] in ("hostel", "pg") or not p["food"] else "2500"
    maint = 0 if p["cat"] in ("hostel", "pg") else random.choice([0, 200, 300, 500])
    term = random.choice(["long", "both"]) if p["cat"] != "flat" else "long"
    furnish = "furnished" if p["cat"] != "flat" else random.choice(["semi", "unfurnished", "furnished"])
    elig = "students" if p["cat"] == "hostel" else "both"
    avail_from = "current_date" if any(r["avail"] for r in p["rooms"]) else "current_date + 30"
    featured = "true" if p["i"] in (1, 14, 23) else "false"
    bhk = ('2' if '2BHK' in p['name'] else '1' if '1BHK' in p['name'] else random.choice(['1', '2', '3'])) if p['cat'] == 'flat' else 'null'
    desc = DESC[p["cat"]].format(name=p["name"], loc=loc[1])
    landmarks = random.choice(["Near the main market and bus stand", "Close to a hospital and medical stores", "Near the temple and the vegetable market", "Opposite a petrol pump; ATMs nearby"])
    out.append(f"""insert into public.properties (id, owner_id, name, category, description, address, location_id, lat, lng, gender, furnishing,
  bhk, eligibility, rental_term, total_rooms, deposit, maintenance, electricity_charge, electricity_note, food_included, food_charge, brokerage,
  house_rules, entry_time, exit_time, food_timings, nearby_landmarks, available_from, min_stay_months, max_occupancy, contact_name,
  status, is_featured, is_demo, published_at, created_at, views_count, contact_clicks)
values ({q(p['id'])}, null, {q(p['name'])}, {q(p['cat'])}, {q(desc)}, {q('Near ' + loc[1] + ', Sikar, Rajasthan 332001')},
  (select id from public.locations where slug = {q(loc[0])}), {p['lat']:.5f}, {p['lng']:.5f}, {q(p['gender'])}, {q(furnish)},
  {bhk}, {q(elig)}, {q(term)}, {len(p['rooms']) * random.randint(3, 10)}, {dep}, {maint}, {elec}, {q(elec_note)}, {str(p['food']).lower()}, {food_charge}, 0,
  {q(RULES[p['cat']])}, {'\'06:00\'' if entry != 'null' else 'null'}, {entry}, {food_t}, {q(landmarks)}, {avail_from}, {1 if p['cat'] != 'flat' else 11}, null,
  {q('Demo owner')}, 'approved', {featured}, true, {p['created']}, {p['created']}, {random.randint(20, 900)}, {random.randint(0, 60)});""")
    for r in p["rooms"]:
        out.append(f"insert into public.room_types (property_id, sharing, rent, deposit, total_beds, available_beds, ac, attached_bathroom) values ({q(p['id'])}, {q(r['sharing'])}, {r['rent']}, {r['deposit']}, {r['beds']}, {r['avail']}, {str(r['ac']).lower()}, {str(r['bath']).lower()});")
    out.append("insert into public.property_amenities (property_id, amenity_id) values " + ", ".join(f"({q(p['id'])}, {q(a)})" for a in p["am"]) + ";")
    imgs = IMGS[p["cat"]][:]
    random.shuffle(imgs)
    out.append("insert into public.property_images (property_id, path, sort, is_cover, caption) values " + ", ".join(
        f"({q(p['id'])}, {q('demo/' + im + '.webp')}, {k}, {str(k == 0).lower()}, 'Sample picture')" for k, im in enumerate(imgs[:4])) + ";")
    out.append(f"insert into public.property_contacts (property_id, phone, whatsapp, is_demo) values ({q(p['id'])}, '90000{p['i']:05d}', '90000{p['i']:05d}', true);")
    out.append("")
out.append("select set_config('app.trusted', 'off', false);")
open("supabase/seed.sql", "w").write("\n".join(out) + "\n")
print(len(props), "demo listings")
