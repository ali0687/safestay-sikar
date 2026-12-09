import { createClient, type SupabaseClient } from '@supabase/supabase-js'
import { SAMPLE_HOSTELS } from './sampleData'
import type { Hostel, OwnerApplication, VisitRequest } from './types'

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined
const key = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined

export const supabase: SupabaseClient | null = url && key ? createClient(url, key) : null
export const usingSampleData = !supabase

// Row shape in the "hostels" table (snake_case) -> app shape.
// eslint-disable-next-line @typescript-eslint/no-explicit-any
function fromRow(r: any): Hostel {
  return {
    id: r.id, name: r.name, gender: r.gender, area: r.area, address: r.address,
    lat: r.lat, lng: r.lng, pricePerMonth: r.price_per_month, messIncluded: r.mess_included,
    vegOnly: r.veg_only, bedsVacant: r.beds_vacant, roomTypes: r.room_types ?? [],
    amenities: r.amenities ?? [],
    safety: {
      femaleWarden: r.female_warden, wardenOnSite: r.warden_on_site, cctv: r.cctv,
      biometricGate: r.biometric_gate, inTime: r.in_time, staffPoliceVerified: r.staff_police_verified,
      fireSafety: r.fire_safety,
    },
    onMainRoad: r.on_main_road, streetLit: r.street_lit, hospitalKm: r.hospital_km,
    policeKm: r.police_km, verifiedOn: r.verified_on, phone: r.phone, photos: r.photos ?? [],
  }
}

let cache: Hostel[] | null = null

export async function listHostels(): Promise<Hostel[]> {
  if (cache) return cache
  if (!supabase) return (cache = SAMPLE_HOSTELS)
  const { data, error } = await supabase.from('hostels').select('*').eq('published', true)
  if (error) throw error
  return (cache = (data ?? []).map(fromRow))
}

export async function getHostel(id: string): Promise<Hostel | undefined> {
  return (await listHostels()).find((h) => h.id === id)
}

function saveLocal(kind: string, row: unknown) {
  const k = 'safestay:' + kind
  const all = JSON.parse(localStorage.getItem(k) ?? '[]')
  all.push({ ...(row as object), at: new Date().toISOString() })
  localStorage.setItem(k, JSON.stringify(all))
}

export async function requestVisit(v: VisitRequest): Promise<void> {
  if (!supabase) return saveLocal('visits', v)
  const { error } = await supabase.from('visit_requests').insert({
    hostel_id: v.hostelId, name: v.name, phone: v.phone, visit_date: v.date, for_whom: v.forWhom,
  })
  if (error) throw error
}

export async function applyAsOwner(o: OwnerApplication): Promise<void> {
  if (!supabase) return saveLocal('owners', o)
  const { error } = await supabase.from('owner_applications').insert({
    owner_name: o.ownerName, phone: o.phone, hostel_name: o.hostelName, area: o.area,
    gender: o.gender, beds: o.beds, notes: o.notes,
  })
  if (error) throw error
}

// Saved hostels live on the phone only.
export function getSaved(): string[] {
  return JSON.parse(localStorage.getItem('safestay:saved') ?? '[]')
}
export function toggleSaved(id: string): string[] {
  const s = new Set(getSaved())
  if (s.has(id)) s.delete(id)
  else s.add(id)
  const arr = [...s]
  localStorage.setItem('safestay:saved', JSON.stringify(arr))
  return arr
}
