import { BadgeCheck, Ban, CalendarDays, Clock, Flag, IndianRupee, Info, MapPin, MessageCircle, Phone, School, Share2, ShieldAlert, Star, Users, Utensils } from 'lucide-react'
import { lazy, Suspense, useEffect, useState, type FormEvent } from 'react'
import { Link, useLocation, useNavigate, useParams } from 'react-router-dom'
import { FavButton, PropertyCard } from '../components/PropertyCard'
import { useToast } from '../components/toast'
import { Badge, Button, Card, EmptyState, ErrorState, Field, IconButton, LinkButton, Select, Sheet, Skeleton, Spinner, Textarea, TopBar } from '../components/ui'
import { useAuth } from '../lib/auth'
import { CATEGORY, GENDER, SHARING, fmtDate, fmtTime, km, rupees, telHref, waHref, walkMin } from '../lib/format'
import { useT } from '../lib/i18n'
import { unwrap, useAmenities, useNearbyCoaching, useProperty, useReviews, useSearch } from '../lib/queries'
import { errorMessage, mediaUrl, supabase } from '../lib/supabase'
import { useQuery } from '@tanstack/react-query'

const MapView = lazy(() => import('../components/MapView'))

function Row({ label, value }: { label: React.ReactNode; value: React.ReactNode }) {
  return <div className="flex justify-between gap-4 py-2 text-sm"><dt className="text-muted">{label}</dt><dd className="text-right font-medium">{value}</dd></div>
}

function Contact({ id, name }: { id: string; name: string }) {
  const { userId } = useAuth(); const nav = useNavigate(); const loc = useLocation(); const toast = useToast()
  const [c, setC] = useState<{ name: string | null; phone: string; whatsapp: string; alternate: string | null; isDemo: boolean } | null>(null)
  const [busy, setBusy] = useState(false)
  async function reveal() {
    if (!userId) return nav('/login?next=' + encodeURIComponent(loc.pathname))
    setBusy(true)
    const { data, error } = await supabase.rpc('reveal_contact', { p_property: id })
    setBusy(false)
    if (error) return toast.err(errorMessage(error))
    setC(data)
  }
  const click = (type: 'call_click' | 'whatsapp_click') => { supabase.rpc('log_contact_click', { p_property: id, p_type: type }) }
  const msg = `Hi, I found ${name} on SafeStay Sikar. Is a bed available?`
  if (!c) return <Button variant="primary" size="lg" className="w-full" loading={busy} onClick={reveal}><Phone className="size-4" />View contact number</Button>
  return (
    <div className="flex flex-col gap-3">
      <div className="rounded-xl bg-canvas p-3">
        <p className="text-xs text-muted">{c.name ?? 'Owner'}</p>
        <p className="text-xl font-bold tracking-wide tabular-nums">+91 {c.phone.slice(-10).replace(/(\d{5})(\d{5})/, '$1 $2')}</p>
        {c.alternate && <p className="text-sm text-muted">Alternate: +91 {c.alternate.slice(-10)}</p>}
      </div>
      {c.isDemo ? <p className="flex gap-2 rounded-xl bg-amber-50 p-3 text-sm text-amber-900"><Info className="size-4 shrink-0" />This is a demo listing. The number is not real, so calling and WhatsApp are turned off.</p> : (
        <div className="grid grid-cols-2 gap-2">
          <LinkButton href={telHref(c.phone)} onClick={() => click('call_click')}><Phone className="size-4" />Call owner</LinkButton>
          <LinkButton variant="whatsapp" href={waHref(c.whatsapp, msg)} target="_blank" rel="noreferrer" onClick={() => click('whatsapp_click')}><MessageCircle className="size-4" />WhatsApp</LinkButton>
        </div>
      )}
    </div>
  )
}

function ReportSheet({ id, open, onClose }: { id: string; open: boolean; onClose: () => void }) {
  const toast = useToast(); const [reason, setReason] = useState('wrong_info'); const [details, setDetails] = useState(''); const [busy, setBusy] = useState(false)
  async function send(e: FormEvent) {
    e.preventDefault(); setBusy(true)
    const { error } = await supabase.from('reports').insert({ property_id: id, reason, details: details.trim() || null })
    setBusy(false); if (error) return toast.err(errorMessage(error))
    toast.ok('Report sent. Our team will review it.'); onClose()
  }
  return (
    <Sheet open={open} onClose={onClose} title="Report this listing">
      <form onSubmit={send} className="flex flex-col gap-4">
        <Field label="What's wrong?"><Select value={reason} onChange={(e) => setReason(e.target.value)}>
          <option value="wrong_info">Wrong rent, photos or details</option><option value="already_rented">Already rented / not available</option>
          <option value="asked_advance_payment">Owner asked for payment before a visit</option><option value="fake_listing">Fake listing</option>
          <option value="duplicate">Duplicate listing</option><option value="misbehaviour">Owner misbehaved</option><option value="safety">Safety concern</option><option value="other">Other</option>
        </Select></Field>
        <Field label="Details (optional)"><Textarea rows={3} maxLength={2000} value={details} onChange={(e) => setDetails(e.target.value)} /></Field>
        <Button type="submit" loading={busy}>Send report</Button>
      </form>
    </Sheet>
  )
}

function Reviews({ id }: { id: string }) {
  const r = useReviews(id); const { userId } = useAuth(); const toast = useToast()
  const [rating, setRating] = useState(0); const [comment, setComment] = useState(''); const [open, setOpen] = useState(false)
  const avg = r.data?.length ? r.data.reduce((a, x) => a + x.rating, 0) / r.data.length : null
  async function submit(e: FormEvent) {
    e.preventDefault(); if (!rating) return toast.err('Choose a rating')
    const { error } = await supabase.from('reviews').upsert({ property_id: id, user_id: userId, rating, comment: comment.trim() || null }, { onConflict: 'property_id,user_id' })
    if (error) return toast.err(errorMessage(error))
    toast.ok('Thanks for your review'); setOpen(false); r.refetch()
  }
  return (
    <section className="flex flex-col gap-3">
      <div className="flex items-center justify-between"><h2 className="text-lg font-bold">Reviews {avg && <span className="ml-1 inline-flex items-center gap-1 text-base"><Star className="size-4 fill-amber-400 text-amber-400" />{avg.toFixed(1)} · {r.data!.length}</span>}</h2>
        {userId && <Button size="sm" variant="secondary" onClick={() => setOpen(!open)}>Write a review</Button>}</div>
      {open && (
        <form onSubmit={submit} className="flex flex-col gap-3 rounded-2xl bg-canvas p-3">
          <p className="text-xs text-muted">Only people who visited or stayed here can review.</p>
          <div className="flex gap-1" role="radiogroup" aria-label="Rating">{[1, 2, 3, 4, 5].map((n) => (
            <button key={n} type="button" role="radio" aria-checked={rating === n} aria-label={`${n} star`} onClick={() => setRating(n)} className="flex size-11 items-center justify-center"><Star className={'size-7 ' + (n <= rating ? 'fill-amber-400 text-amber-400' : 'text-slate-300')} /></button>))}</div>
          <Textarea rows={3} maxLength={1500} placeholder="What was it like?" value={comment} onChange={(e) => setComment(e.target.value)} aria-label="Review" />
          <Button type="submit">Post review</Button>
        </form>
      )}
      {r.data?.length === 0 && <p className="text-sm text-muted">No reviews yet.</p>}
      {r.data?.map((x) => (
        <div key={x.id} className="rounded-2xl border border-line p-3">
          <div className="flex items-center gap-1">{[1, 2, 3, 4, 5].map((n) => <Star key={n} className={'size-4 ' + (n <= x.rating ? 'fill-amber-400 text-amber-400' : 'text-slate-200')} />)}<span className="ml-2 text-xs text-muted">{fmtDate(x.created_at)}</span></div>
          {x.comment && <p className="mt-1 text-sm">{x.comment}</p>}
        </div>
      ))}
    </section>
  )
}

export default function PropertyDetail() {
  const { id } = useParams(); const { t } = useT(); const nav = useNavigate(); const toast = useToast()
  const q = useProperty(id); const amen = useAmenities(); const near = useNearbyCoaching(id)
  const meta = useQuery({ queryKey: ['owner-meta', id], enabled: !!id, queryFn: () => unwrap<{ ownerVerified: boolean; memberSince: string | null; listings: number } | null>(supabase.rpc('property_owner_meta', { p_property: id })) })
  const p = q.data
  const similar = useSearch({ category: p ? [p.category] : undefined, gender: p?.gender === 'any' ? undefined : p?.gender, limit: 7 }, !!p)
  const [report, setReport] = useState(false)

  useEffect(() => {
    if (!id || sessionStorage.getItem('v:' + id)) return
    sessionStorage.setItem('v:' + id, '1'); supabase.rpc('record_view', { p_property: id })
  }, [id])

  if (q.isLoading) return <div><Skeleton className="aspect-[16/10] w-full rounded-none" /><div className="flex flex-col gap-3 p-4"><Skeleton className="h-6 w-2/3" /><Skeleton className="h-4 w-1/2" /><Skeleton className="h-24 w-full" /></div></div>
  if (q.error) return <><TopBar title="Property" /><ErrorState error={q.error} retry={() => q.refetch()} /></>
  if (!p) return <><TopBar title="Property" /><EmptyState icon={<Ban className="size-6" />} title="Listing not available" body="It may have been rented out or removed." action={<Button onClick={() => nav('/search')}>Search again</Button>} /></>

  const amenities = amen.data?.filter((a) => p.property_amenities.some((x) => x.amenity_id === a.id)) ?? []
  const live = p.status === 'approved'
  const share = async () => {
    const url = window.location.href
    try { if (navigator.share) await navigator.share({ title: p.name, url }); else { await navigator.clipboard.writeText(url); toast.ok('Link copied') } } catch { /* cancelled */ }
  }

  return (
    <div className="mx-auto max-w-3xl pb-28">
      <TopBar title={p.name} right={<><IconButton label="Share" onClick={share}><Share2 className="size-5" /></IconButton>{live && <FavButton id={p.id} className="shadow-none" />}</>} />
      {!live && <p className="bg-amber-50 px-4 py-2 text-sm text-amber-900">Preview: this listing is <strong>{p.status}</strong> and not visible to students.</p>}

      <div className="no-scrollbar flex snap-x snap-mandatory overflow-x-auto bg-navy-50" aria-label="Photos">
        {p.property_images.length === 0 && <div className="flex aspect-[16/10] w-full items-center justify-center text-muted">No photos yet</div>}
        {p.property_images.map((im, i) => (
          <figure key={im.id} className="relative w-full shrink-0 snap-center">
            <img src={mediaUrl(im.path)!} alt={im.caption ?? `${p.name} photo ${i + 1}`} className="aspect-[16/10] w-full object-cover" loading={i ? 'lazy' : 'eager'} />
            <figcaption className="absolute right-3 bottom-3 rounded-full bg-navy-900/70 px-2.5 py-1 text-xs text-white">{i + 1} / {p.property_images.length}</figcaption>
          </figure>
        ))}
      </div>

      <div className="flex flex-col gap-6 p-4">
        <div className="flex flex-col gap-2">
          <div className="flex flex-wrap gap-1.5">
            <Badge tone="navy">{CATEGORY[p.category]}{p.bhk ? ` · ${p.bhk}BHK` : ''}</Badge><Badge tone="blue">{GENDER[p.gender]}</Badge>
            {p.is_verified && <Badge tone="teal"><BadgeCheck className="size-3.5" />Verified on {fmtDate(p.verified_at)}</Badge>}
            {p.is_demo && <Badge tone="amber">Demo listing · sample data</Badge>}
            <Badge tone={p.available_beds > 0 ? 'green' : 'red'}>{p.available_beds > 0 ? `${p.available_beds} of ${p.total_beds} beds free` : 'Full right now'}</Badge>
          </div>
          <h1 className="text-2xl font-bold text-navy-900">{p.name}</h1>
          <p className="flex items-start gap-1.5 text-sm text-muted"><MapPin className="mt-0.5 size-4 shrink-0" />{p.address}{p.locations && `, ${p.locations.name}`}</p>
          <p className="mt-1"><span className="text-3xl font-extrabold text-navy-900">{rupees(p.rent_min)}</span><span className="text-sm text-muted"> /month{p.rent_max > p.rent_min ? ` to ${rupees(p.rent_max)}` : ''}</span></p>
        </div>

        <Card className="p-4">
          <h2 className="mb-1 flex items-center gap-2 font-bold"><IndianRupee className="size-4 text-teal-700" />Rent and charges</h2>
          <dl className="divide-y divide-line">
            <Row label="Monthly rent" value={p.rent_max > p.rent_min ? `${rupees(p.rent_min)} – ${rupees(p.rent_max)}` : rupees(p.rent_min)} />
            <Row label="Security deposit" value={rupees(p.deposit || Math.min(...p.room_types.map((r) => r.deposit)))} />
            <Row label="Maintenance" value={p.maintenance ? rupees(p.maintenance) + '/month' : 'None'} />
            <Row label="Electricity" value={p.electricity_note ?? (p.electricity_charge ? rupees(p.electricity_charge) + '/month' : 'Ask owner')} />
            <Row label="Food" value={p.food_included ? (p.food_charge ? `${rupees(p.food_charge)}/month extra` : 'Included in rent') : 'Not provided'} />
            <Row label="Brokerage" value={p.brokerage ? rupees(p.brokerage) : <span className="text-teal-700">₹0 · No brokerage</span>} />
            {p.other_charges && <Row label="Other charges" value={p.other_charges} />}
          </dl>
        </Card>

        <section className="flex flex-col gap-2">
          <h2 className="text-lg font-bold">Rooms</h2>
          {p.room_types.map((r) => (
            <div key={r.id} className="flex items-center justify-between gap-3 rounded-2xl border border-line bg-white p-3">
              <div><p className="font-semibold">{SHARING[r.sharing]}{r.ac ? ' · AC' : ''}{r.attached_bathroom ? ' · Attached bath' : ''}</p>
                <p className="text-xs text-muted">Deposit {rupees(r.deposit)} · {r.total_beds} beds</p></div>
              <div className="text-right"><p className="font-bold">{rupees(r.rent)}</p>
                <Badge tone={r.is_available && r.available_beds > 0 ? 'green' : 'red'}>{r.is_available && r.available_beds > 0 ? `${r.available_beds} free` : 'Full'}</Badge></div>
            </div>
          ))}
        </section>

        {p.property_videos.length > 0 && (
          <section className="flex flex-col gap-2"><h2 className="text-lg font-bold">Videos</h2>
            {p.property_videos.map((v) => <video key={v.id} src={mediaUrl(v.path)!} controls preload="metadata" className="w-full rounded-2xl bg-black" />)}</section>)}

        <section className="flex flex-col gap-2"><h2 className="text-lg font-bold">{t('Facilities')}</h2>
          <div className="flex flex-wrap gap-2">{amenities.map((a) => <span key={a.id} className="rounded-full border border-line bg-white px-3 py-1.5 text-sm">{a.label}</span>)}</div></section>

        {p.description && <section className="flex flex-col gap-2"><h2 className="text-lg font-bold">About this place</h2><p className="text-sm leading-relaxed whitespace-pre-line text-ink">{p.description}</p></section>}

        <Card className="p-4">
          <dl className="divide-y divide-line">
            <Row label="Who can stay" value={`${GENDER[p.gender]} · ${p.eligibility === 'students' ? 'Students' : p.eligibility === 'professionals' ? 'Working professionals' : 'Students and professionals'}`} />
            <Row label="Furnishing" value={p.furnishing === 'semi' ? 'Semi-furnished' : p.furnishing === 'furnished' ? 'Furnished' : 'Unfurnished'} />
            <Row label="Available from" value={p.available_from ? fmtDate(p.available_from) : 'Now'} />
            <Row label="Minimum stay" value={`${p.min_stay_months} month${p.min_stay_months === 1 ? '' : 's'}`} />
            <Row label="Rental period" value={p.rental_term === 'both' ? 'Short or long term' : p.rental_term === 'short' ? 'Short term' : 'Long term'} />
            {(p.entry_time || p.exit_time) && <Row label={<span className="flex items-center gap-1"><Clock className="size-3.5" />Gate timings</span>} value={`${fmtTime(p.entry_time)} – ${fmtTime(p.exit_time)}`} />}
            {p.food_timings && <Row label={<span className="flex items-center gap-1"><Utensils className="size-3.5" />Mess timings</span>} value={p.food_timings} />}
          </dl>
        </Card>

        {p.house_rules && <section className="flex flex-col gap-2"><h2 className="text-lg font-bold">{t('House rules')}</h2><p className="text-sm leading-relaxed whitespace-pre-line">{p.house_rules}</p></section>}

        <section className="flex flex-col gap-3">
          <h2 className="text-lg font-bold">{t('Location')}</h2>
          {near.data && near.data.length > 0 && (
            <ul className="flex flex-col gap-1.5">{near.data.map((c) => (
              <li key={c.id} className="flex items-center justify-between gap-2 text-sm"><span className="flex items-center gap-2"><School className="size-4 text-teal-700" />{c.name}</span>
                <span className="font-medium whitespace-nowrap">{km(c.distance_km)} · ~{walkMin(c.distance_km)} min walk</span></li>))}</ul>)}
          {p.nearby_landmarks && <p className="text-sm text-muted">Landmarks: {p.nearby_landmarks}</p>}
          {p.lat && p.lng && (<>
            <Suspense fallback={<Spinner />}><MapView single height={220} pins={[{ id: p.id, lat: p.lat, lng: p.lng, name: p.name }]} /></Suspense>
            <a className="text-sm font-semibold text-teal-700" href={`https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}`} target="_blank" rel="noreferrer">Open in Google Maps ↗</a>
          </>)}
          <p className="text-xs text-muted">Distances are straight-line estimates.</p>
        </section>

        {live && (
          <Card className="flex flex-col gap-3 p-4" >
            <h2 className="flex items-center gap-2 font-bold"><Users className="size-4 text-teal-700" />Owner</h2>
            <div className="flex items-center gap-2 text-sm">
              <span className="font-medium">{p.contact_name ?? 'Owner'}</span>
              {meta.data?.ownerVerified ? <Badge tone="teal"><BadgeCheck className="size-3.5" />ID verified</Badge> : <Badge>ID not verified</Badge>}
              {meta.data && meta.data.listings > 1 && <span className="text-xs text-muted">{meta.data.listings} listings</span>}
            </div>
            {p.contact_visibility === 'hidden'
              ? <p className="text-sm text-muted">The owner prefers to be contacted through visit or booking requests.</p>
              : <Contact id={p.id} name={p.name} />}
          </Card>
        )}

        <div className="flex gap-3 rounded-2xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-950">
          <ShieldAlert className="size-5 shrink-0 text-amber-800" />
          <div><strong>Visit before you pay.</strong> Never send money to an account you can't verify, and ask for a receipt. <Link to="/page/safety" className="font-semibold underline">Safety tips</Link></div>
        </div>

        <Reviews id={p.id} />

        <button onClick={() => setReport(true)} className="flex min-h-11 items-center gap-2 self-start text-sm font-semibold text-red-700"><Flag className="size-4" />{t('Report listing')}</button>

        {similar.data && similar.data.filter((s) => s.id !== p.id).length > 0 && (
          <section className="-mx-4 flex flex-col gap-3"><h2 className="px-4 text-lg font-bold">{t('Similar properties')}</h2>
            <div className="no-scrollbar flex gap-3 overflow-x-auto px-4 pb-2">{similar.data.filter((s) => s.id !== p.id).slice(0, 6).map((s) => <PropertyCard key={s.id} p={s} compact />)}</div></section>)}
      </div>

      {live && (
        <div className="pb-safe fixed inset-x-0 bottom-0 z-40 border-t border-line bg-white/95 backdrop-blur">
          <div className="mx-auto flex max-w-3xl gap-2 p-3">
            <Button variant="secondary" size="lg" className="flex-1" onClick={() => nav(`/property/${p.id}/visit`)}><CalendarDays className="size-4" />Visit</Button>
            <Button variant="accent" size="lg" className="flex-[1.6]" disabled={p.available_beds <= 0} onClick={() => nav(`/property/${p.id}/book`)}>{p.available_beds > 0 ? 'Request booking' : 'Full right now'}</Button>
          </div>
        </div>
      )}
      <ReportSheet id={p.id} open={report} onClose={() => setReport(false)} />
    </div>
  )
}
