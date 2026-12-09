import type { Hostel } from './types'

export interface ScoreItem { key: string; label: string; ok: boolean; weight: number }

export function safetyItems(h: Hostel): ScoreItem[] {
  const s = h.safety
  const items: ScoreItem[] = [
    { key: 'verified', label: h.verifiedOn ? `Visited by our team on ${fmtDate(h.verifiedOn)}` : 'Not yet visited by our team', ok: !!h.verifiedOn, weight: 2 },
    { key: 'warden', label: h.gender === 'girls' ? 'Female warden' : 'Warden', ok: h.gender === 'girls' ? s.femaleWarden : true, weight: 1.5 },
    { key: 'onsite', label: 'Warden lives on site', ok: s.wardenOnSite, weight: 1 },
    { key: 'cctv', label: 'CCTV at gate and corridors', ok: s.cctv, weight: 1 },
    { key: 'gate', label: 'Biometric or logged entry', ok: s.biometricGate, weight: 1 },
    { key: 'intime', label: s.inTime ? `Gate closes at ${fmtTime(s.inTime)}` : 'No fixed in-time', ok: !!s.inTime, weight: 1 },
    { key: 'staff', label: 'All staff police-verified', ok: s.staffPoliceVerified, weight: 1 },
    { key: 'fire', label: 'Fire extinguishers and exit', ok: s.fireSafety, weight: 0.5 },
    { key: 'road', label: 'On a main road', ok: h.onMainRoad, weight: 0.5 },
    { key: 'lit', label: 'Street lit at night', ok: h.streetLit, weight: 0.5 },
  ]
  return items
}

// 0 to 5, one decimal.
export function safetyScore(h: Hostel): number {
  const items = safetyItems(h)
  const total = items.reduce((a, i) => a + i.weight, 0)
  const got = items.reduce((a, i) => a + (i.ok ? i.weight : 0), 0)
  return Math.round((got / total) * 50) / 10
}

export function fmtDate(iso: string): string {
  return new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
}

export function fmtTime(hhmm: string): string {
  const [h, m] = hhmm.split(':').map(Number)
  const ap = h >= 12 ? 'PM' : 'AM'
  return `${((h + 11) % 12) + 1}:${String(m).padStart(2, '0')} ${ap}`
}

export function rupees(n: number): string {
  return '₹' + n.toLocaleString('en-IN')
}
