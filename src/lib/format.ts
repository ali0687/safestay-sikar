import type { BookingStatus, Category, Gender, Sharing, VisitStatus } from './types'

export const rupees = (n: number | null | undefined) => (n == null ? '—' : '₹' + Math.round(n).toLocaleString('en-IN'))

export const rentRange = (min: number, max: number) => (min === max || !max ? rupees(min) : `${rupees(min)}–${rupees(max).slice(1)}`)

export const CATEGORY: Record<Category, string> = { hostel: 'Hostel', pg: 'PG', room: 'Room', flat: 'Flat', apartment: 'Apartment' }
export const GENDER: Record<Gender, string> = { boys: 'Boys', girls: 'Girls', any: 'Boys & girls' }
export const SHARING: Record<Sharing, string> = { single: 'Single', double: 'Double sharing', triple: 'Triple sharing', four: 'Four sharing', entire: 'Entire flat' }
export const SHARING_SHORT: Record<Sharing, string> = { single: 'Single', double: '2 sharing', triple: '3 sharing', four: '4 sharing', entire: 'Entire flat' }
export const TIME_SLOTS: Record<string, string> = { '09-11': '9–11 AM', '11-13': '11 AM–1 PM', '13-15': '1–3 PM', '15-17': '3–5 PM', '17-19': '5–7 PM' }

export const BOOKING_STATUS: Record<BookingStatus, { label: string; tone: Tone }> = {
  pending: { label: 'Pending', tone: 'amber' }, accepted: { label: 'Accepted, confirm now', tone: 'teal' },
  rejected: { label: 'Rejected', tone: 'red' }, visit_scheduled: { label: 'Visit first', tone: 'blue' },
  confirmed: { label: 'Confirmed', tone: 'green' }, cancelled: { label: 'Cancelled', tone: 'gray' }, completed: { label: 'Completed', tone: 'gray' },
}
export const VISIT_STATUS: Record<VisitStatus, { label: string; tone: Tone }> = {
  requested: { label: 'Requested', tone: 'amber' }, accepted: { label: 'Accepted', tone: 'green' }, rejected: { label: 'Declined', tone: 'red' },
  completed: { label: 'Visited', tone: 'gray' }, cancelled: { label: 'Cancelled', tone: 'gray' },
}
export type Tone = 'gray' | 'green' | 'teal' | 'amber' | 'red' | 'blue' | 'navy'

export function fmtDate(d: string | null | undefined, opts: Intl.DateTimeFormatOptions = { day: 'numeric', month: 'short', year: 'numeric' }) {
  if (!d) return '—'
  const date = /^\d{4}-\d{2}-\d{2}$/.test(d) ? new Date(d + 'T00:00:00') : new Date(d)
  return date.toLocaleDateString('en-IN', opts)
}
export function fmtTime(t: string | null | undefined) {
  if (!t) return '—'
  const [h, m] = t.split(':').map(Number)
  return `${((h + 11) % 12) + 1}:${String(m).padStart(2, '0')} ${h >= 12 ? 'PM' : 'AM'}`
}
export function timeAgo(d: string) {
  const s = (Date.now() - new Date(d).getTime()) / 1000
  if (s < 60) return 'just now'
  if (s < 3600) return `${Math.floor(s / 60)} min ago`
  if (s < 86400) return `${Math.floor(s / 3600)} h ago`
  if (s < 86400 * 7) return `${Math.floor(s / 86400)} d ago`
  return fmtDate(d)
}
export const km = (d: number | null | undefined) => (d == null ? null : d < 1 ? `${Math.round(d * 1000)} m` : `${d.toFixed(1)} km`)
export const walkMin = (d: number) => Math.max(1, Math.round(((d * 1.3) / 4.5) * 60))
export const todayISO = () => { const d = new Date(); return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10) }
export const addDaysISO = (days: number) => { const d = new Date(); d.setDate(d.getDate() + days); return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10) }
export const telHref = (n: string) => 'tel:+91' + n.replace(/\D/g, '').slice(-10)
export const waHref = (n: string, text: string) => `https://wa.me/91${n.replace(/\D/g, '').slice(-10)}?text=${encodeURIComponent(text)}`
export const isPhone = (s: string) => /^[6-9]\d{9}$/.test(s.replace(/\D/g, '').slice(-10)) && s.replace(/\D/g, '').length >= 10
