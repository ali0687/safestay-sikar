export type Role = 'student' | 'owner' | 'admin'
export type Category = 'hostel' | 'pg' | 'room' | 'flat' | 'apartment'
export type Gender = 'boys' | 'girls' | 'any'
export type Sharing = 'single' | 'double' | 'triple' | 'four' | 'entire'
export type Furnishing = 'furnished' | 'semi' | 'unfurnished'
export type ListingStatus = 'draft' | 'pending' | 'approved' | 'rejected' | 'paused' | 'suspended'
export type VerificationStatus = 'unverified' | 'pending' | 'verified' | 'rejected'
export type BookingStatus = 'pending' | 'accepted' | 'rejected' | 'visit_scheduled' | 'confirmed' | 'cancelled' | 'completed'
export type VisitStatus = 'requested' | 'accepted' | 'rejected' | 'completed' | 'cancelled'

export interface Location { id: number; name: string; name_hi: string | null; slug: string; lat: number | null; lng: number | null; is_popular: boolean; is_active: boolean; sort: number }
export interface Coaching { id: number; name: string; slug: string; location_id: number | null; lat: number | null; lng: number | null; is_sample: boolean; is_active: boolean }
export interface Amenity { id: string; label: string; label_hi: string | null; icon: string | null; sort: number; is_active: boolean }

export interface Profile {
  id: string; full_name: string | null; phone: string | null; email: string | null; gender: string | null
  coaching_centre_id: number | null; preferred_location_id: number | null; budget_max: number | null
  accommodation_type: Category | null; move_in_date: string | null; language: 'en' | 'hi'; onboarded: boolean
  is_blocked: boolean; created_at: string
}

export interface SearchRow {
  id: string; name: string; category: Category; gender: Gender; furnishing: Furnishing
  rent_min: number; rent_max: number; deposit: number; available_beds: number; total_beds: number
  is_verified: boolean; is_featured: boolean; is_demo: boolean; food_included: boolean
  location_id: number | null; location_name: string | null; address: string | null; lat: number | null; lng: number | null
  distance_km: number | null; cover_path: string | null; amenity_ids: string[]; sharing_types: Sharing[]
  rating_avg: number | null; rating_count: number; created_at: string; total_count: number
}

export interface RoomType { id: string; property_id: string; sharing: Sharing; rent: number; deposit: number; total_beds: number; available_beds: number; ac: boolean; attached_bathroom: boolean; is_available: boolean }
export interface PropertyImage { id: string; property_id: string; path: string; caption: string | null; sort: number; is_cover: boolean }
export interface PropertyVideo { id: string; property_id: string; path: string; sort: number }

export interface Property {
  id: string; owner_id: string | null; city: string; name: string; category: Category; description: string | null
  address: string | null; location_id: number | null; lat: number | null; lng: number | null; gender: Gender
  furnishing: Furnishing; bhk: number | null; eligibility: 'students' | 'professionals' | 'both'; rental_term: 'short' | 'long' | 'both'
  total_rooms: number; total_beds: number; available_beds: number; rent_min: number; rent_max: number
  deposit: number; maintenance: number; electricity_charge: number | null; electricity_note: string | null
  food_included: boolean; food_charge: number | null; brokerage: number; other_charges: string | null
  house_rules: string | null; entry_time: string | null; exit_time: string | null; food_timings: string | null
  nearby_landmarks: string | null; available_from: string | null; min_stay_months: number; max_occupancy: number | null
  contact_name: string | null; contact_visibility: 'on_request' | 'hidden'; preferred_contact: 'call' | 'whatsapp' | 'both'
  status: ListingStatus; status_note: string | null; is_verified: boolean; verified_at: string | null
  is_featured: boolean; featured_until: string | null; possible_duplicate_of: string | null
  views_count: number; contact_clicks: number; is_demo: boolean; published_at: string | null; created_at: string; updated_at: string
}

export interface PropertyFull extends Property {
  room_types: RoomType[]; property_images: PropertyImage[]; property_videos: PropertyVideo[]
  property_amenities: { amenity_id: string }[]; locations: { name: string; name_hi: string | null } | null
}

export interface Booking {
  id: string; property_id: string; room_type_id: string | null; student_id: string; owner_id: string | null
  move_in_date: string; duration_months: number; rent: number; deposit: number; name: string; phone: string
  message: string | null; status: BookingStatus; owner_note: string | null; suggested_room_type_id: string | null
  created_at: string; updated_at: string
  properties?: { name: string; category: Category; address: string | null } | null
  room_types?: { sharing: Sharing; ac: boolean } | null
}

export interface Visit {
  id: string; property_id: string; student_id: string; owner_id: string | null; visit_date: string; time_slot: string
  name: string; phone: string; message: string | null; status: VisitStatus; owner_note: string | null; created_at: string
  properties?: { name: string; address: string | null } | null
}

export interface Enquiry { id: string; property_id: string; student_id: string | null; owner_id: string | null; type: 'contact_reveal' | 'call_click' | 'whatsapp_click' | 'message'; message: string | null; created_at: string; properties?: { name: string } | null }
export interface Notification { id: string; type: string; title: string; body: string | null; link: string | null; read_at: string | null; created_at: string }
export interface Review { id: string; property_id: string; user_id: string; rating: number; comment: string | null; status: string; created_at: string }
export interface Report { id: string; reporter_id: string | null; property_id: string | null; reported_user_id: string | null; reason: string; details: string | null; status: 'open' | 'reviewing' | 'resolved' | 'dismissed'; admin_note: string | null; created_at: string; properties?: { name: string } | null }
export interface SavedSearch { id: string; name: string; params: SearchParams; notify: boolean; created_at: string }

export interface SearchParams {
  q?: string; category?: Category[]; gender?: Gender; sharing?: Sharing[]; rentMin?: number; rentMax?: number
  amenities?: string[]; furnishing?: Furnishing[]; bhk?: number; depositMax?: number; availableNow?: boolean; verifiedOnly?: boolean
  food?: boolean; coachingId?: number; locationId?: number; maxKm?: number; term?: 'short' | 'long'
  featuredOnly?: boolean; ids?: string[]; sort?: 'recommended' | 'price_asc' | 'price_desc' | 'recent' | 'popular' | 'distance'
  limit?: number; offset?: number
}

export interface Settings {
  payments_enabled?: boolean; payment_methods?: string[]
  auth_methods?: { email_otp?: boolean; phone_otp?: boolean; google?: boolean }
  support_phone?: string | null; support_email?: string | null; booking_terms?: string; city?: string
}
