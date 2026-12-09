import { AREAS } from './places'
import { distanceKm, walkMinutes } from './geo'
import { safetyScore } from './safety'
import type { Gender, Hostel } from './types'

export const FILTERS = ['femaleWarden', 'cctv', 'mess', 'walk10', 'biometric', 'verified'] as const
export type FilterKey = (typeof FILTERS)[number]

export interface Search { area: string; gender: Gender; filters: FilterKey[]; maxPrice: number | null }

export function toParams(s: Search): string {
  const p = new URLSearchParams({ area: s.area, g: s.gender })
  if (s.filters.length) p.set('f', s.filters.join(','))
  if (s.maxPrice) p.set('max', String(s.maxPrice))
  return p.toString()
}

export function fromParams(p: URLSearchParams): Search {
  return {
    area: p.get('area') ?? AREAS[0].id,
    gender: (p.get('g') as Gender) ?? 'girls',
    filters: (p.get('f')?.split(',').filter(Boolean) ?? []) as FilterKey[],
    maxPrice: p.get('max') ? Number(p.get('max')) : null,
  }
}

export interface Ranked { hostel: Hostel; score: number; walk: number }

export function walkFrom(areaId: string, h: Hostel): number {
  const a = AREAS.find((x) => x.id === areaId) ?? AREAS[0]
  return walkMinutes(distanceKm(a.lat, a.lng, h.lat, h.lng))
}

export function rank(all: Hostel[], s: Search): Ranked[] {
  return all
    .filter((h) => h.gender === s.gender)
    .map((h) => ({ hostel: h, score: safetyScore(h), walk: walkFrom(s.area, h) }))
    .filter(({ hostel: h, walk }) =>
      s.filters.every((f) => {
        switch (f) {
          case 'femaleWarden': return h.safety.femaleWarden
          case 'cctv': return h.safety.cctv
          case 'mess': return h.messIncluded
          case 'walk10': return walk <= 10
          case 'biometric': return h.safety.biometricGate
          case 'verified': return !!h.verifiedOn
        }
      }),
    )
    .filter(({ hostel }) => !s.maxPrice || hostel.pricePerMonth <= s.maxPrice)
    .sort((a, b) => b.score - a.score || a.walk - b.walk)
}
