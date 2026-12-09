import type { SearchParams } from './types'

const ARR = ['category', 'sharing', 'amenities', 'furnishing'] as const
const NUM = ['rentMin', 'rentMax', 'depositMax', 'coachingId', 'locationId', 'maxKm', 'bhk'] as const
const BOOL = ['availableNow', 'verifiedOnly', 'food', 'featuredOnly'] as const
const STR = ['q', 'gender', 'term', 'sort'] as const

export function toQuery(p: SearchParams): string {
  const u = new URLSearchParams()
  for (const k of STR) if (p[k]) u.set(k, String(p[k]))
  for (const k of NUM) if (p[k] != null && !Number.isNaN(p[k])) u.set(k, String(p[k]))
  for (const k of BOOL) if (p[k]) u.set(k, '1')
  for (const k of ARR) if (p[k]?.length) u.set(k, (p[k] as string[]).join(','))
  return u.toString()
}

export function fromQuery(u: URLSearchParams): SearchParams {
  const p: Record<string, unknown> = {}
  for (const k of STR) if (u.get(k)) p[k] = u.get(k)
  for (const k of NUM) if (u.get(k)) p[k] = Number(u.get(k))
  for (const k of BOOL) if (u.get(k) === '1') p[k] = true
  for (const k of ARR) if (u.get(k)) p[k] = u.get(k)!.split(',').filter(Boolean)
  return p as SearchParams
}

export const searchLink = (p: SearchParams) => '/search?' + toQuery(p)

export function countFilters(p: SearchParams): number {
  let n = 0
  for (const k of ARR) n += p[k]?.length ?? 0
  for (const k of ['rentMin', 'rentMax', 'depositMax', 'maxKm', 'bhk'] as const) if (p[k] != null) n++
  for (const k of BOOL) if (p[k]) n++
  if (p.gender && p.gender !== 'any') n++
  if (p.term) n++
  return n
}
