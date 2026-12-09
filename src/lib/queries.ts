import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useAuth } from './auth'
import { supabase } from './supabase'
import type { Amenity, Booking, Coaching, Enquiry, Location, Notification, PropertyFull, Review, SavedSearch, SearchParams, SearchRow, Settings, Visit } from './types'

const day = 24 * 3600 * 1000

async function unwrap<T>(p: PromiseLike<{ data: T | null; error: unknown }>): Promise<T> {
  const { data, error } = await p
  if (error) throw error
  return data as T
}

// ---------- reference data ----------
export const useLocations = () => useQuery({ queryKey: ['locations'], staleTime: day,
  queryFn: () => unwrap<Location[]>(supabase.from('locations').select('*').eq('is_active', true).order('sort')) })
export const useCoaching = () => useQuery({ queryKey: ['coaching'], staleTime: day,
  queryFn: () => unwrap<Coaching[]>(supabase.from('coaching_centres').select('*').eq('is_active', true).order('name')) })
export const useAmenities = () => useQuery({ queryKey: ['amenities'], staleTime: day,
  queryFn: () => unwrap<Amenity[]>(supabase.from('amenities').select('*').eq('is_active', true).order('sort')) })
export const useSettings = () => useQuery({ queryKey: ['settings'], staleTime: day,
  queryFn: async () => {
    const rows = await unwrap<{ key: string; value: unknown }[]>(supabase.from('app_settings').select('key,value'))
    return Object.fromEntries(rows.map((r) => [r.key, r.value])) as Settings
  } })
export const useContentPage = (slug: string) => useQuery({ queryKey: ['page', slug], staleTime: day,
  queryFn: () => unwrap<{ slug: string; title: string; title_hi: string | null; body: string; body_hi: string | null; updated_at: string } | null>(
    supabase.from('content_pages').select('*').eq('slug', slug).maybeSingle()) })

// ---------- search ----------
export function useSearch(params: SearchParams, enabled = true) {
  return useQuery({
    queryKey: ['search', params], enabled, placeholderData: keepPreviousData, staleTime: 60_000,
    queryFn: () => unwrap<SearchRow[]>(supabase.rpc('search_properties', { p: params })),
  })
}

export const PROPERTY_SELECT = '*, room_types(*), property_images(*), property_videos(*), property_amenities(amenity_id), locations(name,name_hi)'
export function useProperty(id: string | undefined) {
  return useQuery({
    queryKey: ['property', id], enabled: !!id,
    queryFn: async () => {
      const p = await unwrap<PropertyFull | null>(supabase.from('properties').select(PROPERTY_SELECT).eq('id', id!).maybeSingle())
      if (p) {
        p.property_images.sort((a, b) => Number(b.is_cover) - Number(a.is_cover) || a.sort - b.sort)
        p.room_types.sort((a, b) => a.rent - b.rent)
      }
      return p
    },
  })
}
export const useNearbyCoaching = (id: string | undefined) => useQuery({ queryKey: ['nearby', id], enabled: !!id,
  queryFn: () => unwrap<{ id: number; name: string; distance_km: number }[]>(supabase.rpc('nearby_coaching', { p_property: id })) })
export const useReviews = (id: string | undefined) => useQuery({ queryKey: ['reviews', id], enabled: !!id,
  queryFn: () => unwrap<Review[]>(supabase.from('reviews').select('*').eq('property_id', id!).eq('status', 'published').order('created_at', { ascending: false })) })

// ---------- favourites ----------
export function useFavouriteIds() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['favs', userId], enabled: !!userId,
    queryFn: async () => new Set((await unwrap<{ property_id: string }[]>(supabase.from('favourites').select('property_id'))).map((f) => f.property_id)) })
}
export function useToggleFavourite() {
  const qc = useQueryClient(); const { userId } = useAuth()
  return useMutation({
    mutationFn: async ({ id, on }: { id: string; on: boolean }) => {
      if (on) await unwrap(supabase.from('favourites').insert({ user_id: userId, property_id: id }))
      else await unwrap(supabase.from('favourites').delete().eq('property_id', id))
    },
    onMutate: ({ id, on }) => {
      qc.setQueryData<Set<string>>(['favs', userId], (s) => { const n = new Set(s); if (on) n.add(id); else n.delete(id); return n })
    },
    onSettled: () => qc.invalidateQueries({ queryKey: ['favs'] }),
  })
}

// ---------- student activity ----------
export function useMyBookings() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['my-bookings', userId], enabled: !!userId,
    queryFn: () => unwrap<Booking[]>(supabase.from('bookings').select('*, properties(name,category,address), room_types!bookings_room_type_id_fkey(sharing,ac)').eq('student_id', userId!).order('created_at', { ascending: false })) })
}
export function useMyVisits() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['my-visits', userId], enabled: !!userId,
    queryFn: () => unwrap<Visit[]>(supabase.from('property_visits').select('*, properties(name,address)').eq('student_id', userId!).order('visit_date', { ascending: false })) })
}
export function useNotifications() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['notifications', userId], enabled: !!userId, refetchInterval: 60_000,
    queryFn: () => unwrap<Notification[]>(supabase.from('notifications').select('*').order('created_at', { ascending: false }).limit(100)) })
}
export function useSavedSearches() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['saved-searches', userId], enabled: !!userId,
    queryFn: () => unwrap<SavedSearch[]>(supabase.from('saved_searches').select('*').order('created_at', { ascending: false })) })
}

// ---------- owner ----------
export function useOwnerEnquiries() {
  const { userId } = useAuth()
  return useQuery({ queryKey: ['owner-enquiries', userId], enabled: !!userId,
    queryFn: () => unwrap<Enquiry[]>(supabase.from('enquiries').select('*, properties(name)').eq('owner_id', userId!).order('created_at', { ascending: false }).limit(200)) })
}

export { unwrap }
