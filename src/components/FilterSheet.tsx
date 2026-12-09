import { useEffect, useState } from 'react'
import { CATEGORY, SHARING } from '../lib/format'
import { useAmenities, useCoaching, useLocations } from '../lib/queries'
import type { Category, Furnishing, Gender, SearchParams, Sharing } from '../lib/types'
import { Button, Chip, Field, Input, Select, Sheet, Toggle } from './ui'

function toggle<T>(arr: T[] | undefined, v: T): T[] { const a = arr ?? []; return a.includes(v) ? a.filter((x) => x !== v) : [...a, v] }

export default function FilterSheet({ open, onClose, value, onApply }: { open: boolean; onClose: () => void; value: SearchParams; onApply: (p: SearchParams) => void }) {
  const [p, setP] = useState<SearchParams>(value)
  useEffect(() => { if (open) setP(value) }, [open, value])
  const amen = useAmenities(); const coaching = useCoaching(); const locs = useLocations()
  const num = (s: string) => (s ? Number(s.replace(/\D/g, '')) : undefined)

  return (
    <Sheet open={open} onClose={onClose} title="Filters"
      footer={<div className="flex gap-2">
        <Button variant="secondary" className="flex-1" onClick={() => setP({ q: p.q, sort: p.sort })}>Clear all</Button>
        <Button variant="accent" className="flex-[2]" onClick={() => { onApply(p); onClose() }}>Show results</Button>
      </div>}>
      <div className="flex flex-col gap-6">
        <fieldset className="flex flex-col gap-2"><legend className="mb-2 text-sm font-semibold">Budget per month (₹)</legend>
          <div className="grid grid-cols-2 gap-2">
            <Field label="Minimum"><Input inputMode="numeric" value={p.rentMin ?? ''} onChange={(e) => setP({ ...p, rentMin: num(e.target.value) })} placeholder="0" /></Field>
            <Field label="Maximum"><Input inputMode="numeric" value={p.rentMax ?? ''} onChange={(e) => setP({ ...p, rentMax: num(e.target.value) })} placeholder="Any" /></Field>
          </div>
          <div className="flex flex-wrap gap-2">{[3000, 5000, 8000, 12000].map((n) => <Chip key={n} on={p.rentMax === n} onClick={() => setP({ ...p, rentMax: n })}>Under ₹{n.toLocaleString('en-IN')}</Chip>)}</div>
        </fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">Property type</legend>
          <div className="flex flex-wrap gap-2">{(Object.keys(CATEGORY) as Category[]).map((c) => <Chip key={c} on={p.category?.includes(c)} onClick={() => setP({ ...p, category: toggle(p.category, c) })}>{CATEGORY[c]}</Chip>)}</div></fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">For</legend>
          <div className="flex flex-wrap gap-2">{([['any', 'Any'], ['boys', 'Boys'], ['girls', 'Girls']] as [Gender, string][]).map(([g, l]) => <Chip key={g} on={(p.gender ?? 'any') === g} onClick={() => setP({ ...p, gender: g === 'any' ? undefined : g })}>{l}</Chip>)}</div></fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">Room type</legend>
          <div className="flex flex-wrap gap-2">{(Object.keys(SHARING) as Sharing[]).map((s) => <Chip key={s} on={p.sharing?.includes(s)} onClick={() => setP({ ...p, sharing: toggle(p.sharing, s) })}>{SHARING[s]}</Chip>)}</div>
          {(p.category?.some((c) => c === 'flat' || c === 'apartment')) && <div className="mt-2 flex flex-wrap gap-2">{[1, 2, 3].map((b) => <Chip key={b} on={p.bhk === b} onClick={() => setP({ ...p, bhk: p.bhk === b ? undefined : b })}>{b}BHK</Chip>)}</div>}
        </fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">Facilities</legend>
          <div className="flex flex-wrap gap-2">{amen.data?.map((a) => <Chip key={a.id} on={p.amenities?.includes(a.id)} onClick={() => setP({ ...p, amenities: toggle(p.amenities, a.id) })}>{a.label}</Chip>)}</div></fieldset>

        <fieldset className="flex flex-col gap-3"><legend className="mb-2 text-sm font-semibold">Distance from coaching</legend>
          <Select aria-label="Coaching institute" value={p.coachingId ?? ''} onChange={(e) => setP({ ...p, coachingId: e.target.value ? Number(e.target.value) : undefined, maxKm: e.target.value ? p.maxKm ?? 2 : undefined })}>
            <option value="">Any coaching</option>{coaching.data?.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select>
          {p.coachingId && <div className="flex flex-wrap gap-2">{[0.5, 1, 2, 3].map((k) => <Chip key={k} on={p.maxKm === k} onClick={() => setP({ ...p, maxKm: k })}>Within {k < 1 ? '500 m' : `${k} km`}</Chip>)}</div>}
          {!p.coachingId && <Select aria-label="Area" value={p.locationId ?? ''} onChange={(e) => setP({ ...p, locationId: e.target.value ? Number(e.target.value) : undefined })}>
            <option value="">All areas</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select>}
        </fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">Furnishing</legend>
          <div className="flex flex-wrap gap-2">{([['furnished', 'Furnished'], ['semi', 'Semi-furnished'], ['unfurnished', 'Unfurnished']] as [Furnishing, string][]).map(([f, l]) => <Chip key={f} on={p.furnishing?.includes(f)} onClick={() => setP({ ...p, furnishing: toggle(p.furnishing, f) })}>{l}</Chip>)}</div></fieldset>

        <fieldset><legend className="mb-2 text-sm font-semibold">Rental period</legend>
          <div className="flex flex-wrap gap-2">{([[undefined, 'Any'], ['short', 'Short term'], ['long', 'Long term']] as const).map(([v, l]) => <Chip key={l} on={p.term === v} onClick={() => setP({ ...p, term: v })}>{l}</Chip>)}</div></fieldset>

        <Field label="Maximum deposit (₹)"><Input inputMode="numeric" value={p.depositMax ?? ''} onChange={(e) => setP({ ...p, depositMax: num(e.target.value) })} placeholder="Any" /></Field>

        <div className="flex flex-col divide-y divide-line rounded-2xl border border-line px-4">
          <Toggle label="Available now (beds free today)" checked={!!p.availableNow} onChange={(v) => setP({ ...p, availableNow: v || undefined })} />
          <Toggle label="Verified properties only" checked={!!p.verifiedOnly} onChange={(v) => setP({ ...p, verifiedOnly: v || undefined })} />
          <Toggle label="Food included" checked={!!p.food} onChange={(v) => setP({ ...p, food: v || undefined })} />
        </div>
      </div>
    </Sheet>
  )
}
