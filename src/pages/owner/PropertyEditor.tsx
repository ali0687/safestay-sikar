import { ArrowDown, ArrowUp, Check, Crosshair, ImagePlus, Plus, Star, Trash2, Video } from 'lucide-react'
import { useEffect, useState, type ReactNode } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { useQueryClient } from '@tanstack/react-query'
import { useToast } from '../../components/toast'
import { Badge, Button, Card, Chip, ErrorState, Field, IconButton, Input, Select, Spinner, Textarea, Toggle, TopBar, cx } from '../../components/ui'
import { useAuth } from '../../lib/auth'
import { CATEGORY, GENDER, SHARING, rupees } from '../../lib/format'
import { useAmenities, useLocations, useProperty } from '../../lib/queries'
import { MEDIA_BUCKET, errorMessage, mediaUrl, supabase } from '../../lib/supabase'
import type { Category, Furnishing, Gender, PropertyFull, Sharing } from '../../lib/types'
import { STATUS } from './OwnerProperties'

const STEPS = ['Basic information', 'Property details', 'Rent and charges', 'Facilities', 'Photos and videos', 'Contact', 'Availability and rules', 'Preview and submit']
type Room = { id?: string; sharing: Sharing; ac: boolean; attached_bathroom: boolean; total_beds: number; available_beds: number; rent: number; deposit: number; is_available: boolean }
const n = (s: string) => (s === '' ? 0 : Number(s.replace(/\D/g, '')))

async function shrink(file: File): Promise<Blob> {
  if (!file.type.startsWith('image/') || file.size < 600_000) return file
  const img = await createImageBitmap(file)
  const scale = Math.min(1, 1600 / Math.max(img.width, img.height))
  const c = document.createElement('canvas'); c.width = Math.round(img.width * scale); c.height = Math.round(img.height * scale)
  c.getContext('2d')!.drawImage(img, 0, 0, c.width, c.height)
  return await new Promise((res) => c.toBlob((b) => res(b ?? file), 'image/jpeg', 0.82))
}

export default function PropertyEditor() {
  const { id } = useParams(); const [u, setU] = useSearchParams(); const nav = useNavigate(); const toast = useToast(); const qc = useQueryClient()
  const { userId } = useAuth()
  const step = Math.min(8, Math.max(1, Number(u.get('step') ?? 1)))
  const prop = useProperty(id)
  const locs = useLocations(); const amen = useAmenities()
  const [f, setF] = useState<Record<string, unknown>>({})
  const [rooms, setRooms] = useState<Room[]>([])
  const [amenities, setAmenities] = useState<string[]>([])
  const [contact, setContact] = useState({ phone: '', whatsapp: '', alternate: '' })
  const [busy, setBusy] = useState(false)
  const [errors, setErrors] = useState<Record<string, string>>({})

  const p = prop.data
  useEffect(() => {
    if (!p) return
    setF({ ...p }); setRooms(p.room_types.map((r) => ({ ...r }))); setAmenities(p.property_amenities.map((a) => a.amenity_id))
    supabase.from('property_contacts').select('phone,whatsapp,alternate').eq('property_id', p.id).maybeSingle()
      .then(({ data }) => data && setContact({ phone: data.phone ?? '', whatsapp: data.whatsapp ?? '', alternate: data.alternate ?? '' }))
  }, [p])

  if (id && prop.isLoading) return <Spinner className="py-24" />
  if (id && (prop.error || !p)) return <><TopBar title="Edit property" /><ErrorState error={prop.error ?? new Error('Listing not found')} /></>

  const v = (k: string) => (f[k] ?? '') as string
  const set = (k: string) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value })
  const go = (s: number) => { setErrors({}); setU({ step: String(s) }); window.scrollTo(0, 0) }
  const refresh = () => { qc.invalidateQueries({ queryKey: ['property', id] }); qc.invalidateQueries({ queryKey: ['owner-props'] }) }

  async function update(fields: Record<string, unknown>) {
    const { error } = await supabase.from('properties').update(fields).eq('id', id!)
    if (error) throw error
  }

  async function saveStep() {
    const e: Record<string, string> = {}
    setBusy(true)
    try {
      if (step === 1) {
        if (v('name').trim().length < 3) e.name = 'Enter the property name'
        if (!v('category')) e.category = 'Choose a category'
        if (!v('address').trim()) e.address = 'Enter the address'
        if (!f.location_id) e.location_id = 'Choose the locality'
        if (Object.keys(e).length) { setErrors(e); return }
        const row = { name: v('name').trim(), category: v('category'), description: v('description').trim() || null, address: v('address').trim(), location_id: Number(f.location_id),
          lat: f.lat ? Number(f.lat) : null, lng: f.lng ? Number(f.lng) : null }
        if (!id) {
          const { data, error } = await supabase.from('properties').insert({ ...row, contact_name: null }).select('id').single()
          if (error) throw error
          nav(`/owner/properties/${data.id}/edit?step=2`, { replace: true }); return
        }
        await update(row)
      } else if (step === 2) {
        if (rooms.length === 0) { setErrors({ rooms: 'Add at least one room type' }); return }
        const keys = rooms.map((r) => r.sharing + r.ac); if (new Set(keys).size !== keys.length) { setErrors({ rooms: 'Each room type (sharing + AC) can be added once' }); return }
        if (rooms.some((r) => r.available_beds > r.total_beds)) { setErrors({ rooms: 'Available beds cannot be more than total beds' }); return }
        await update({ gender: v('gender') || 'any', furnishing: v('furnishing') || 'furnished', total_rooms: n(String(f.total_rooms ?? 0)), bhk: f.bhk ? Number(f.bhk) : null, max_occupancy: f.max_occupancy ? n(String(f.max_occupancy)) : null })
        await saveRooms(false)
      } else if (step === 3) {
        if (rooms.some((r) => !r.rent)) { setErrors({ rooms: 'Enter the rent for every room type' }); return }
        await saveRooms(true)
        await update({ deposit: Math.min(...rooms.map((r) => r.deposit)), maintenance: n(String(f.maintenance ?? 0)), electricity_charge: f.electricity_charge ? n(String(f.electricity_charge)) : null,
          electricity_note: v('electricity_note') || null, food_included: !!f.food_included, food_charge: f.food_charge ? n(String(f.food_charge)) : null, brokerage: n(String(f.brokerage ?? 0)), other_charges: v('other_charges') || null })
      } else if (step === 4) {
        await supabase.from('property_amenities').delete().eq('property_id', id!)
        if (amenities.length) { const { error } = await supabase.from('property_amenities').insert(amenities.map((a) => ({ property_id: id, amenity_id: a }))); if (error) throw error }
        if (amenities.includes('food') !== !!f.food_included) await update({ food_included: amenities.includes('food') })
      } else if (step === 6) {
        const ph = contact.phone.replace(/\D/g, '').slice(-10)
        if (!/^[6-9]\d{9}$/.test(ph)) { setErrors({ phone: 'Enter a valid 10-digit mobile number' }); return }
        const wa = contact.whatsapp.replace(/\D/g, '').slice(-10); const alt = contact.alternate.replace(/\D/g, '').slice(-10)
        const { error } = await supabase.from('property_contacts').upsert({ property_id: id, phone: ph, whatsapp: wa || ph, alternate: alt || null })
        if (error) throw error
        await update({ contact_name: v('contact_name') || null, preferred_contact: v('preferred_contact') || 'call', contact_visibility: v('contact_visibility') || 'on_request' })
      } else if (step === 7) {
        await update({ available_from: v('available_from') || null, min_stay_months: n(String(f.min_stay_months ?? 1)), rental_term: v('rental_term') || 'long', eligibility: v('eligibility') || 'students',
          house_rules: v('house_rules') || null, entry_time: v('entry_time') || null, exit_time: v('exit_time') || null, food_timings: v('food_timings') || null, nearby_landmarks: v('nearby_landmarks') || null })
      }
      refresh(); go(step + 1)
    } catch (err) { toast.err(errorMessage(err)) } finally { setBusy(false) }
  }

  async function saveRooms(withRent: boolean) {
    const existing = p?.room_types.map((r) => r.id) ?? []
    const keep = rooms.filter((r) => r.id).map((r) => r.id!)
    const removed = existing.filter((x) => !keep.includes(x))
    if (removed.length) { const { error } = await supabase.from('room_types').delete().in('id', removed); if (error) throw error }
    for (const r of rooms) {
      const row = { property_id: id, sharing: r.sharing, ac: r.ac, attached_bathroom: r.attached_bathroom, total_beds: r.total_beds, available_beds: r.available_beds, is_available: r.is_available,
        ...(withRent || !r.id ? { rent: r.rent, deposit: r.deposit } : {}) }
      const { error } = r.id ? await supabase.from('room_types').update(row).eq('id', r.id) : await supabase.from('room_types').insert(row)
      if (error) throw error
    }
    const fresh = await prop.refetch(); setRooms(fresh.data?.room_types.map((x) => ({ ...x })) ?? [])
  }

  async function submit() {
    setBusy(true)
    const { error } = await supabase.rpc('submit_property', { p_property: id })
    setBusy(false); if (error) return toast.err(errorMessage(error))
    toast.ok('Submitted. Our team will review it, usually within 1–2 days.'); refresh(); nav('/owner/properties')
  }

  const Nav = ({ children }: { children?: ReactNode }) => (
    <div className="pb-safe sticky bottom-0 z-20 -mx-4 mt-2 flex gap-2 border-t border-line bg-white px-4 py-3">
      {step > 1 && <Button variant="secondary" onClick={() => go(step - 1)}>Back</Button>}
      {children ?? <Button className="flex-1" loading={busy} onClick={saveStep}>{id ? 'Save and continue' : 'Create draft and continue'}</Button>}
    </div>
  )

  return (
    <div className="mx-auto min-h-screen max-w-2xl bg-white">
      <TopBar title={id ? 'Edit property' : 'Add a property'} sub={`Step ${step} of 8 · ${STEPS[step - 1]}`} right={p && <Badge tone={STATUS[p.status].tone} className="mr-2">{STATUS[p.status].label}</Badge>} />
      <div className="flex gap-1 px-4 pt-3" aria-hidden>{STEPS.map((_, i) => <span key={i} className={cx('h-1.5 flex-1 rounded-full', i < step ? 'bg-teal-600' : 'bg-line')} />)}</div>
      {id && <div className="no-scrollbar flex gap-1 overflow-x-auto px-3 pt-2">{STEPS.map((s, i) => <button key={s} onClick={() => go(i + 1)} className={cx('min-h-9 shrink-0 rounded-full px-3 text-xs font-medium', step === i + 1 ? 'bg-navy-900 text-white' : 'text-muted')}>{i + 1}. {s}</button>)}</div>}
      {p?.status === 'approved' && <p className="mx-4 mt-3 rounded-xl bg-amber-50 p-3 text-xs text-amber-900">This listing is live. Changing the name, address, map location, type or gender sends it back for approval.</p>}

      <div className="flex flex-col gap-5 p-4">
        {step === 1 && (<>
          <Field label="Property name" required error={errors.name}><Input value={v('name')} onChange={set('name')} maxLength={120} placeholder="e.g. Shree Balaji Boys Hostel" /></Field>
          <fieldset><legend className="mb-2 text-sm font-medium">Category <span className="text-red-600">*</span></legend>
            <div className="flex flex-wrap gap-2">{(Object.keys(CATEGORY) as Category[]).map((c) => <Chip key={c} on={v('category') === c} onClick={() => setF({ ...f, category: c })}>{CATEGORY[c]}</Chip>)}</div>
            {errors.category && <p className="mt-1 text-xs font-medium text-red-700">{errors.category}</p>}</fieldset>
          <Field label="Description" hint="What makes it a good place to stay and study?"><Textarea rows={4} maxLength={4000} value={v('description')} onChange={set('description')} /></Field>
          <Field label="Full address" required error={errors.address}><Textarea rows={2} value={v('address')} onChange={set('address')} placeholder="House no., street, near landmark, Sikar 332001" /></Field>
          <Field label="Locality" required error={errors.location_id}><Select value={String(f.location_id ?? '')} onChange={set('location_id')}><option value="">Choose…</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select></Field>
          <fieldset className="flex flex-col gap-2"><legend className="mb-1 text-sm font-medium">Map location</legend>
            <p className="text-xs text-muted">Stand at the property and tap the button, or copy the coordinates from Google Maps (long-press the spot).</p>
            <Button type="button" variant="secondary" onClick={() => navigator.geolocation?.getCurrentPosition((pos) => setF({ ...f, lat: pos.coords.latitude.toFixed(6), lng: pos.coords.longitude.toFixed(6) }), () => toast.err('Could not get your location'), { enableHighAccuracy: true })}><Crosshair className="size-4" />Use my current location</Button>
            <div className="grid grid-cols-2 gap-2"><Field label="Latitude"><Input inputMode="decimal" value={String(f.lat ?? '')} onChange={set('lat')} placeholder="27.6235" /></Field><Field label="Longitude"><Input inputMode="decimal" value={String(f.lng ?? '')} onChange={set('lng')} placeholder="75.1525" /></Field></div>
            {f.lat && f.lng ? <a href={`https://www.google.com/maps/search/?api=1&query=${f.lat},${f.lng}`} target="_blank" rel="noreferrer" className="text-sm font-semibold text-teal-700">Check on Google Maps ↗</a> : null}
          </fieldset>
          <Nav />
        </>)}

        {step === 2 && (<>
          <fieldset><legend className="mb-2 text-sm font-medium">Who can stay</legend><div className="flex flex-wrap gap-2">{(Object.keys(GENDER) as Gender[]).map((g) => <Chip key={g} on={(v('gender') || 'any') === g} onClick={() => setF({ ...f, gender: g })}>{g === 'any' ? 'Co-ed' : GENDER[g]}</Chip>)}</div></fieldset>
          <fieldset><legend className="mb-2 text-sm font-medium">Furnishing</legend><div className="flex flex-wrap gap-2">{([['furnished', 'Furnished'], ['semi', 'Semi-furnished'], ['unfurnished', 'Unfurnished']] as [Furnishing, string][]).map(([k, l]) => <Chip key={k} on={(v('furnishing') || 'furnished') === k} onClick={() => setF({ ...f, furnishing: k })}>{l}</Chip>)}</div></fieldset>
          <div className="grid grid-cols-2 gap-3">
            <Field label="Total rooms"><Input inputMode="numeric" value={String(f.total_rooms ?? '')} onChange={set('total_rooms')} /></Field>
            {['flat', 'apartment'].includes(v('category')) ? <Field label="BHK"><Select value={String(f.bhk ?? '')} onChange={set('bhk')}><option value="">—</option>{[1, 2, 3, 4].map((b) => <option key={b} value={b}>{b}BHK</option>)}</Select></Field>
              : <Field label="Max occupancy"><Input inputMode="numeric" value={String(f.max_occupancy ?? '')} onChange={set('max_occupancy')} /></Field>}
          </div>
          <RoomsEditor rooms={rooms} setRooms={setRooms} withRent={false} error={errors.rooms} />
          <Nav />
        </>)}

        {step === 3 && (<>
          <RoomsEditor rooms={rooms} setRooms={setRooms} withRent error={errors.rooms} />
          <div className="grid grid-cols-2 gap-3">
            <Field label="Maintenance (₹/month)"><Input inputMode="numeric" value={String(f.maintenance ?? '')} onChange={set('maintenance')} placeholder="0" /></Field>
            <Field label="Brokerage (₹)" hint="Default ₹0"><Input inputMode="numeric" value={String(f.brokerage ?? '')} onChange={set('brokerage')} placeholder="0" /></Field>
            <Field label="Electricity (₹/month)" hint="Leave empty if by meter"><Input inputMode="numeric" value={String(f.electricity_charge ?? '')} onChange={set('electricity_charge')} /></Field>
            <Field label="Food charge (₹/month)" hint="Empty if included"><Input inputMode="numeric" value={String(f.food_charge ?? '')} onChange={set('food_charge')} /></Field>
          </div>
          <Field label="Electricity note"><Input value={v('electricity_note')} onChange={set('electricity_note')} placeholder="e.g. Included / ₹9 per unit by sub-meter" /></Field>
          <Toggle label="Food included in rent" checked={!!f.food_included} onChange={(x) => setF({ ...f, food_included: x })} />
          <Field label="Other charges"><Input value={v('other_charges')} onChange={set('other_charges')} placeholder="e.g. Laundry ₹300/month (optional)" /></Field>
          <Nav />
        </>)}

        {step === 4 && (<>
          <p className="text-sm text-muted">Tick everything the property has. Students filter by these.</p>
          <div className="flex flex-wrap gap-2">{amen.data?.map((a) => <Chip key={a.id} on={amenities.includes(a.id)} onClick={() => setAmenities(amenities.includes(a.id) ? amenities.filter((x) => x !== a.id) : [...amenities, a.id])}>{amenities.includes(a.id) && <Check className="size-4" />}{a.label}</Chip>)}</div>
          <Nav />
        </>)}

        {step === 5 && p && <MediaStep p={p} userId={userId!} onChange={() => prop.refetch()} nav={<Nav><Button className="flex-1" onClick={() => p.property_images.length ? go(6) : toast.err('Add at least one photo')}>Continue</Button></Nav>} />}

        {step === 6 && (<>
          <Field label="Contact person name"><Input value={v('contact_name')} onChange={set('contact_name')} maxLength={80} autoComplete="name" /></Field>
          <Field label="Mobile number" required error={errors.phone}><Input inputMode="numeric" maxLength={10} value={contact.phone} onChange={(e) => setContact({ ...contact, phone: e.target.value.replace(/\D/g, '') })} /></Field>
          <Field label="WhatsApp number" hint="Leave empty if same as mobile"><Input inputMode="numeric" maxLength={10} value={contact.whatsapp} onChange={(e) => setContact({ ...contact, whatsapp: e.target.value.replace(/\D/g, '') })} /></Field>
          <Field label="Alternate number (optional)"><Input inputMode="numeric" maxLength={10} value={contact.alternate} onChange={(e) => setContact({ ...contact, alternate: e.target.value.replace(/\D/g, '') })} /></Field>
          <Field label="Preferred contact method"><Select value={v('preferred_contact') || 'call'} onChange={set('preferred_contact')}><option value="call">Phone call</option><option value="whatsapp">WhatsApp</option><option value="both">Both</option></Select></Field>
          <Field label="Who can see your number" hint="Numbers are never public. Each view is recorded for you."><Select value={v('contact_visibility') || 'on_request'} onChange={set('contact_visibility')}>
            <option value="on_request">Logged-in students who tap “View contact”</option><option value="hidden">Nobody. Contact me only through visit and booking requests</option></Select></Field>
          <Nav />
        </>)}

        {step === 7 && (<>
          <div className="grid grid-cols-2 gap-3">
            <Field label="Available from"><Input type="date" value={v('available_from')} onChange={set('available_from')} /></Field>
            <Field label="Minimum stay (months)"><Input inputMode="numeric" value={String(f.min_stay_months ?? 1)} onChange={set('min_stay_months')} /></Field>
            <Field label="Rental period"><Select value={v('rental_term') || 'long'} onChange={set('rental_term')}><option value="long">Long term</option><option value="short">Short term</option><option value="both">Both</option></Select></Field>
            <Field label="Suitable for"><Select value={v('eligibility') || 'students'} onChange={set('eligibility')}><option value="students">Students</option><option value="professionals">Working professionals</option><option value="both">Both</option></Select></Field>
            <Field label="Gate opens"><Input type="time" value={v('entry_time').slice(0, 5)} onChange={set('entry_time')} /></Field>
            <Field label="Gate closes"><Input type="time" value={v('exit_time').slice(0, 5)} onChange={set('exit_time')} /></Field>
          </div>
          <Field label="Mess timings"><Input value={v('food_timings')} onChange={set('food_timings')} placeholder="Breakfast 7:30–9, Lunch 1–2:30, Dinner 8–9:30" /></Field>
          <Field label="House rules"><Textarea rows={4} value={v('house_rules')} onChange={set('house_rules')} placeholder="Visitors, silence hours, notice period…" /></Field>
          <Field label="Nearby landmarks"><Input value={v('nearby_landmarks')} onChange={set('nearby_landmarks')} placeholder="Near SBI ATM, opposite park" /></Field>
          <Nav />
        </>)}

        {step === 8 && p && (<>
          <Card className="flex flex-col gap-2 p-4">
            <h2 className="text-lg font-bold">{p.name}</h2>
            <p className="text-sm text-muted">{CATEGORY[p.category]} · {GENDER[p.gender]} · {p.address}</p>
            <p className="text-sm">{p.room_types.length} room type(s), {rupees(p.rent_min)}–{rupees(p.rent_max)} · {p.available_beds}/{p.total_beds} beds free</p>
            <p className="text-sm">{p.property_images.length} photo(s) · {p.property_amenities.length} facilities</p>
            <Link to={`/property/${p.id}`} className="text-sm font-semibold text-teal-700">Open full preview as students will see it</Link>
          </Card>
          <ul className="flex flex-col gap-1 text-sm">
            {[['Address and locality', !!p.address && !!p.location_id, 1], ['Room types and rent', p.room_types.length > 0 && p.room_types.every((r) => r.rent > 0), 3], ['At least one photo', p.property_images.length > 0, 5], ['Contact number', !!contact.phone, 6], ['Map location (recommended)', !!p.lat, 1]].map(([l, ok, s]) => (
              <li key={l as string} className="flex items-center justify-between gap-2"><span className={ok ? 'text-ink' : 'text-red-700'}>{ok ? '✓' : '✕'} {l as string}</span>{!ok && <button className="text-xs font-semibold text-teal-700" onClick={() => go(s as number)}>Fix</button>}</li>))}
          </ul>
          {['draft', 'rejected'].includes(p.status)
            ? <Nav><Button variant="accent" className="flex-1" loading={busy} onClick={submit}>Submit for approval</Button></Nav>
            : <><p className="rounded-xl bg-canvas p-3 text-sm">Status: <strong>{STATUS[p.status].label}</strong>. Your changes are saved.</p><Nav><Button className="flex-1" onClick={() => nav('/owner/properties')}>Done</Button></Nav></>}
        </>)}
      </div>
    </div>
  )
}

function RoomsEditor({ rooms, setRooms, withRent, error }: { rooms: Room[]; setRooms: (r: Room[]) => void; withRent: boolean; error?: string }) {
  const upd = (i: number, k: keyof Room, val: unknown) => setRooms(rooms.map((r, j) => (j === i ? { ...r, [k]: val } : r)))
  return (
    <fieldset className="flex flex-col gap-3"><legend className="mb-1 text-sm font-medium">Room types {withRent ? 'and rent' : 'and beds'}</legend>
      {rooms.map((r, i) => (
        <Card key={r.id ?? i} className="flex flex-col gap-3 p-3">
          <div className="flex items-center gap-2">
            <Select aria-label="Sharing" value={r.sharing} onChange={(e) => upd(i, 'sharing', e.target.value)} disabled={withRent} className="flex-1">{(Object.keys(SHARING) as Sharing[]).map((s) => <option key={s} value={s}>{SHARING[s]}</option>)}</Select>
            {!withRent && <IconButton label="Remove room type" onClick={() => setRooms(rooms.filter((_, j) => j !== i))}><Trash2 className="size-4 text-red-700" /></IconButton>}
          </div>
          {withRent ? (
            <div className="grid grid-cols-2 gap-2">
              <Field label="Rent per bed (₹/month)" required><Input inputMode="numeric" value={r.rent || ''} onChange={(e) => upd(i, 'rent', n(e.target.value))} /></Field>
              <Field label="Security deposit (₹)"><Input inputMode="numeric" value={r.deposit || ''} onChange={(e) => upd(i, 'deposit', n(e.target.value))} /></Field>
            </div>
          ) : (<>
            <div className="grid grid-cols-2 gap-2">
              <Field label="Total beds"><Input inputMode="numeric" value={r.total_beds || ''} onChange={(e) => upd(i, 'total_beds', n(e.target.value))} /></Field>
              <Field label="Available now"><Input inputMode="numeric" value={r.available_beds || ''} onChange={(e) => upd(i, 'available_beds', n(e.target.value))} /></Field>
            </div>
            <div className="flex flex-wrap gap-2"><Chip on={r.ac} onClick={() => upd(i, 'ac', !r.ac)}>AC</Chip><Chip on={r.attached_bathroom} onClick={() => upd(i, 'attached_bathroom', !r.attached_bathroom)}>Attached bathroom</Chip></div>
          </>)}
        </Card>))}
      {!withRent && <Button type="button" variant="secondary" onClick={() => setRooms([...rooms, { sharing: rooms.length ? 'single' : 'double', ac: false, attached_bathroom: false, total_beds: 2, available_beds: 0, rent: 0, deposit: 0, is_available: true }])}><Plus className="size-4" />Add room type</Button>}
      {error && <p className="text-sm font-medium text-red-700">{error}</p>}
    </fieldset>
  )
}

function MediaStep({ p, userId, onChange, nav }: { p: PropertyFull; userId: string; onChange: () => void; nav: ReactNode }) {
  const toast = useToast(); const [busy, setBusy] = useState(0)
  const imgs = p.property_images
  async function upload(files: FileList | null, kind: 'image' | 'video') {
    if (!files?.length) return
    setBusy(files.length)
    for (const file of Array.from(files)) {
      try {
        if (kind === 'video' && file.size > 50e6) throw new Error(`${file.name} is over 50 MB`)
        const blob = kind === 'image' ? await shrink(file) : file
        const ext = kind === 'image' ? (blob.type === 'image/jpeg' ? 'jpg' : file.name.split('.').pop()?.toLowerCase() || 'jpg') : file.name.split('.').pop()?.toLowerCase() || 'mp4'
        const path = `${userId}/${p.id}/${crypto.randomUUID()}.${ext}`
        const up = await supabase.storage.from(MEDIA_BUCKET).upload(path, blob, { contentType: blob.type || file.type })
        if (up.error) throw up.error
        const ins = kind === 'image'
          ? await supabase.from('property_images').insert({ property_id: p.id, path, sort: imgs.length + 1, is_cover: imgs.length === 0 })
          : await supabase.from('property_videos').insert({ property_id: p.id, path, sort: p.property_videos.length + 1 })
        if (ins.error) throw ins.error
      } catch (e) { toast.err(errorMessage(e)) }
      setBusy((b) => b - 1)
    }
    onChange()
  }
  async function cover(id: string) {
    await supabase.from('property_images').update({ is_cover: false }).eq('property_id', p.id)
    const { error } = await supabase.from('property_images').update({ is_cover: true }).eq('id', id); if (error) toast.err(errorMessage(error)); onChange()
  }
  async function move(i: number, d: number) {
    const a = imgs[i], b = imgs[i + d]; if (!a || !b) return
    await Promise.all([supabase.from('property_images').update({ sort: b.sort }).eq('id', a.id), supabase.from('property_images').update({ sort: a.sort === b.sort ? a.sort + d : a.sort }).eq('id', b.id)]); onChange()
  }
  async function remove(table: 'property_images' | 'property_videos', id: string, path: string) {
    if (!confirm('Delete this file?')) return
    const { error } = await supabase.from(table).delete().eq('id', id); if (error) return toast.err(errorMessage(error))
    if (!path.startsWith('demo/')) await supabase.storage.from(MEDIA_BUCKET).remove([path])
    if (table === 'property_images' && imgs.find((x) => x.id === id)?.is_cover && imgs.length > 1) await cover(imgs.find((x) => x.id !== id)!.id)
    onChange()
  }
  return (<>
    <p className="text-sm text-muted">Add clear photos of the building, rooms, bathroom and mess. Real photos get far more enquiries. Large photos are resized automatically.</p>
    <label className="flex min-h-28 cursor-pointer flex-col items-center justify-center gap-2 rounded-2xl border-2 border-dashed border-navy-200 bg-navy-50 text-sm font-semibold text-navy-700">
      <ImagePlus className="size-7" />{busy ? `Uploading ${busy}…` : 'Add photos'}<input type="file" accept="image/jpeg,image/png,image/webp" multiple className="sr-only" onChange={(e) => upload(e.target.files, 'image')} /></label>
    <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
      {imgs.map((im, i) => (
        <div key={im.id} className="relative overflow-hidden rounded-xl border border-line">
          <img src={mediaUrl(im.path)!} alt="" className="aspect-[4/3] w-full object-cover" />
          {im.is_cover && <Badge tone="teal" className="absolute top-1.5 left-1.5">Cover</Badge>}
          <div className="flex justify-between bg-white p-1">
            <IconButton label="Make cover" className="size-9" onClick={() => cover(im.id)} disabled={im.is_cover}><Star className={cx('size-4', im.is_cover && 'fill-amber-400 text-amber-400')} /></IconButton>
            <IconButton label="Move earlier" className="size-9" onClick={() => move(i, -1)} disabled={i === 0}><ArrowUp className="size-4" /></IconButton>
            <IconButton label="Move later" className="size-9" onClick={() => move(i, 1)} disabled={i === imgs.length - 1}><ArrowDown className="size-4" /></IconButton>
            <IconButton label="Delete photo" className="size-9" onClick={() => remove('property_images', im.id, im.path)}><Trash2 className="size-4 text-red-700" /></IconButton>
          </div>
        </div>))}
    </div>
    <label className="flex min-h-14 cursor-pointer items-center justify-center gap-2 rounded-2xl border border-line text-sm font-semibold"><Video className="size-5" />Add a video (MP4, up to 50 MB)
      <input type="file" accept="video/mp4,video/webm" className="sr-only" onChange={(e) => upload(e.target.files, 'video')} /></label>
    {p.property_videos.map((vd) => <div key={vd.id} className="flex items-center gap-2"><video src={mediaUrl(vd.path)!} className="h-20 rounded-lg bg-black" preload="metadata" /><Button size="sm" variant="danger" onClick={() => remove('property_videos', vd.id, vd.path)}>Delete</Button></div>)}
    {nav}
  </>)
}
