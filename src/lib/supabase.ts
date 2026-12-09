import { createClient } from '@supabase/supabase-js'

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined
const key = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined

export const isConfigured = Boolean(url && key)

// When the database is not configured the app shows a setup notice instead of fake data.
export const supabase = createClient(url ?? 'https://not-configured.invalid', key ?? 'not-configured', {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true, flowType: 'pkce' },
})

export const MEDIA_BUCKET = 'property-media'
export const DOCS_BUCKET = 'owner-docs'

/** Turns a Postgres/Supabase error into a sentence for the user. */
export function errorMessage(e: unknown): string {
  if (!e) return 'Something went wrong'
  if (typeof e === 'string') return e
  const m = (e as { message?: string }).message ?? 'Something went wrong'
  if (m.includes('Failed to fetch')) return 'No internet connection. Please try again.'
  if (m.includes('JWT') || m.includes('not authenticated')) return 'Please log in again.'
  if (m.includes('row-level security')) return 'You do not have permission to do that.'
  if (m.includes('duplicate key')) return 'This already exists.'
  return m
}

export function mediaUrl(path: string | null | undefined): string | null {
  if (!path) return null
  if (path.startsWith('demo/')) return import.meta.env.BASE_URL + path
  if (path.startsWith('http')) return path
  return supabase.storage.from(MEDIA_BUCKET).getPublicUrl(path).data.publicUrl
}
