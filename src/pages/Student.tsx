import { useQuery } from '@tanstack/react-query'
import { Bell, Bookmark, CalendarCheck, ChevronRight, FileText, Globe, Heart, HelpCircle, LogOut, Search as SearchIcon, ShieldCheck, Trash2, UserCog, Users, Building2, LayoutDashboard } from 'lucide-react'
import { useMemo, useState, type FormEvent, type ReactNode } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { PropertyCard, PropertyCardSkeleton } from '../components/PropertyCard'
import { useToast } from '../components/toast'
import { Badge, Button, Card, EmptyState, ErrorState, Field, Input, Select, Sheet, Spinner, Tabs, Textarea, Toggle, TopBar, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { BOOKING_STATUS, SHARING, TIME_SLOTS, VISIT_STATUS, fmtDate, rupees, timeAgo, todayISO } from '../lib/format'
import { useT } from '../lib/i18n'
import { unwrap, useContentPage, useFavouriteIds, useLocations, useMyBookings, useMyVisits, useNotifications, useSavedSearches, useSearch, useSettings } from '../lib/queries'
import { searchLink } from '../lib/search'
import { errorMessage, supabase } from '../lib/supabase'
import type { Booking, RoomType } from '../lib/types'

// ---------------- Favourites + compare ----------------
export function Saved() {
  const favs = useFavouriteIds(); const ids = useMemo(() => [...(favs.data ?? [])], [favs.data])
  const res = useSearch({ ids, limit: 60 }, ids.length > 0)
  const [compare, setCompare] = useState<string[]>([])
  const [show, setShow] = useState(false)
  const rows = res.data ?? []
  const chosen = rows.filter((r) => compare.includes(r.id))
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="Saved properties" back={false} right={rows.length > 1 ? <Button size="sm" variant="secondary" disabled={compare.length < 2} onClick={() => setShow(true)}>Compare ({compare.length})</Button> : undefined} />
      {favs.isLoading || (ids.length > 0 && res.isLoading) ? <div className="grid gap-4 p-4 sm:grid-cols-2"><PropertyCardSkeleton /><PropertyCardSkeleton /></div>
        : ids.length === 0 ? <EmptyState icon={<Heart className="size-6" />} title="Nothing saved yet" body="Tap the heart on any listing to save it. We'll tell you when beds free up." action={<Link to="/search" className="font-semibold text-teal-700">Start searching</Link>} />
        : (<>
          {ids.length > rows.length && <p className="px-4 pt-3 text-xs text-muted">{ids.length - rows.length} saved listing(s) are no longer available.</p>}
          <div className="grid gap-4 p-4 sm:grid-cols-2">
            {rows.map((p) => (
              <div key={p.id} className="flex flex-col gap-2">
                <PropertyCard p={p} />
                <label className="flex min-h-10 items-center gap-2 px-1 text-sm"><input type="checkbox" className="size-5 accent-teal-600" checked={compare.includes(p.id)} disabled={!compare.includes(p.id) && compare.length >= 3}
                  onChange={(e) => setCompare(e.target.checked ? [...compare, p.id] : compare.filter((x) => x !== p.id))} />Compare (up to 3)</label>
              </div>))}
          </div></>)}
      <Sheet open={show} onClose={() => setShow(false)} title="Compare">
        <div className="overflow-x-auto"><table className="w-full text-sm"><tbody>
          {([['Rent', (r) => rupees(r.rent_min)], ['Deposit', (r) => rupees(r.deposit)], ['Beds free', (r) => String(r.available_beds)], ['Area', (r) => r.location_name ?? ''],
            ['Room types', (r) => r.sharing_types.map((s) => SHARING[s]).join(', ')], ['Food', (r) => (r.food_included ? 'Yes' : 'No')], ['Wi-Fi', (r) => (r.amenity_ids.includes('wifi') ? 'Yes' : 'No')],
            ['AC', (r) => (r.amenity_ids.includes('ac') ? 'Yes' : 'No')], ['CCTV', (r) => (r.amenity_ids.includes('cctv') ? 'Yes' : 'No')], ['Verified', (r) => (r.is_verified ? 'Yes' : 'No')],
            ['Rating', (r) => (r.rating_count ? `${r.rating_avg} (${r.rating_count})` : '—')]] as [string, (r: typeof rows[0]) => string][]).map(([k, f]) => (
            <tr key={k} className="border-b border-line"><th scope="row" className="py-2 pr-3 text-left font-medium text-muted">{k}</th>{chosen.map((r) => <td key={r.id} className="py-2 pr-3">{f(r)}</td>)}</tr>))}
          <tr><th></th>{chosen.map((r) => <td key={r.id} className="pt-2 pr-3"><Link to={`/property/${r.id}`} className="font-semibold text-teal-700">{r.name}</Link></td>)}</tr>
        </tbody></table></div>
      </Sheet>
    </div>
  )
}

// ---------------- Bookings ----------------
function BookingCard({ b, onChange }: { b: Booking; onChange: () => void }) {
  const toast = useToast(); const [busy, setBusy] = useState<string | null>(null)
  const suggested = useQuery({ queryKey: ['room', b.suggested_room_type_id], enabled: !!b.suggested_room_type_id,
    queryFn: () => unwrap<RoomType>(supabase.from('room_types').select('*').eq('id', b.suggested_room_type_id!).single()) })
  const history = useQuery({ queryKey: ['history', b.id, b.status], queryFn: () => unwrap<{ to_status: string; note: string | null; created_at: string }[]>(supabase.from('booking_status_history').select('to_status,note,created_at').eq('booking_id', b.id).order('created_at')) })
  async function act(action: string) {
    if (action === 'cancel' && !confirm('Cancel this booking request?')) return
    setBusy(action)
    const { error } = await supabase.rpc('booking_action', { p_booking: b.id, p_action: action })
    setBusy(null); if (error) return toast.err(errorMessage(error))
    toast.ok(action === 'confirm' ? 'Booking confirmed. Your bed is reserved.' : 'Updated'); onChange()
  }
  const s = BOOKING_STATUS[b.status]
  return (
    <Card className="flex flex-col gap-3 p-4">
      <div className="flex items-start justify-between gap-2"><div className="min-w-0"><Link to={`/property/${b.property_id}`} className="font-semibold hover:underline">{b.properties?.name}</Link>
        <p className="text-sm text-muted">{b.room_types ? SHARING[b.room_types.sharing] : 'Room'} · from {fmtDate(b.move_in_date)} · {b.duration_months} mo</p></div><Badge tone={s.tone}>{s.label}</Badge></div>
      <p className="text-sm">Rent <strong>{rupees(b.rent)}</strong> · Deposit <strong>{rupees(b.deposit)}</strong></p>
      {b.owner_note && <p className="rounded-xl bg-canvas p-2.5 text-sm"><span className="font-semibold">Owner: </span>{b.owner_note}</p>}
      {suggested.data && <div className="rounded-xl border border-teal-100 bg-teal-50 p-3 text-sm">The owner suggests <strong>{SHARING[suggested.data.sharing]}{suggested.data.ac ? ' · AC' : ''}</strong> at {rupees(suggested.data.rent)}/month.
        <Button size="sm" variant="accent" className="mt-2 w-full" loading={busy === 'accept_suggestion'} onClick={() => act('accept_suggestion')}>Accept this room</Button></div>}
      {history.data && history.data.length > 1 && <ol className="flex flex-col gap-1 border-l-2 border-line pl-3 text-xs text-muted">{history.data.map((h, i) => <li key={i}>{BOOKING_STATUS[h.to_status as Booking['status']]?.label ?? h.to_status} · {timeAgo(h.created_at)}{h.note ? ` · ${h.note}` : ''}</li>)}</ol>}
      <div className="flex flex-wrap gap-2">
        {b.status === 'accepted' && <Button variant="accent" size="sm" loading={busy === 'confirm'} onClick={() => act('confirm')}>Confirm booking</Button>}
        {b.status === 'visit_scheduled' && <Link to={`/property/${b.property_id}/visit`} className="inline-flex min-h-9 items-center rounded-xl bg-navy-900 px-3 text-sm font-semibold text-white">Schedule the visit</Link>}
        <Link to={`/property/${b.property_id}`} className="inline-flex min-h-9 items-center rounded-xl border border-line px-3 text-sm font-semibold">Contact owner</Link>
        {['pending', 'accepted', 'visit_scheduled', 'confirmed'].includes(b.status) && <Button variant="danger" size="sm" loading={busy === 'cancel'} onClick={() => act('cancel')}>Cancel</Button>}
      </div>
    </Card>
  )
}

export function Bookings() {
  const [u, setU] = useSearchParams(); const tab = (u.get('tab') ?? 'requests') as 'visits' | 'requests' | 'confirmed' | 'past' | 'cancelled'
  const b = useMyBookings(); const v = useMyVisits(); const toast = useToast()
  const all = b.data ?? []
  const groups = {
    requests: all.filter((x) => ['pending', 'accepted', 'visit_scheduled'].includes(x.status)),
    confirmed: all.filter((x) => x.status === 'confirmed'),
    past: all.filter((x) => x.status === 'completed' || x.status === 'rejected'),
    cancelled: all.filter((x) => x.status === 'cancelled'),
  }
  const upcoming = (v.data ?? []).filter((x) => ['requested', 'accepted'].includes(x.status) && x.visit_date >= todayISO())
  const pastVisits = (v.data ?? []).filter((x) => !upcoming.includes(x))
  async function cancelVisit(id: string) {
    if (!confirm('Cancel this visit?')) return
    const { error } = await supabase.rpc('visit_action', { p_visit: id, p_action: 'cancel' })
    if (error) toast.err(errorMessage(error)); else { toast.ok('Visit cancelled'); v.refetch() }
  }
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="My bookings" back={false} />
      <Tabs value={tab} onChange={(t) => setU({ tab: t })} items={[{ id: 'visits', label: 'Visits', count: upcoming.length }, { id: 'requests', label: 'Requests', count: groups.requests.length },
        { id: 'confirmed', label: 'Confirmed', count: groups.confirmed.length }, { id: 'past', label: 'Past' }, { id: 'cancelled', label: 'Cancelled' }]} />
      {(b.isLoading || v.isLoading) ? <Spinner /> : b.error ? <ErrorState error={b.error} retry={() => b.refetch()} /> : (
        <div className="flex flex-col gap-3 p-4">
          {tab === 'visits' ? (<>
            {upcoming.length === 0 && pastVisits.length === 0 && <EmptyState icon={<CalendarCheck className="size-6" />} title="No visits yet" body="Open a listing and tap Visit to book a time." />}
            {[...upcoming, ...pastVisits].map((x) => (
              <Card key={x.id} className="flex flex-col gap-2 p-4">
                <div className="flex items-start justify-between gap-2"><Link to={`/property/${x.property_id}`} className="font-semibold hover:underline">{x.properties?.name}</Link><Badge tone={VISIT_STATUS[x.status].tone}>{VISIT_STATUS[x.status].label}</Badge></div>
                <p className="text-sm text-muted">{fmtDate(x.visit_date, { weekday: 'short', day: 'numeric', month: 'short' })} · {TIME_SLOTS[x.time_slot]}</p>
                {x.owner_note && <p className="rounded-xl bg-canvas p-2.5 text-sm"><span className="font-semibold">Owner: </span>{x.owner_note}</p>}
                {['requested', 'accepted'].includes(x.status) && <Button variant="danger" size="sm" className="self-start" onClick={() => cancelVisit(x.id)}>Cancel visit</Button>}
              </Card>))}
          </>) : (<>
            {groups[tab].length === 0 && <EmptyState icon={<CalendarCheck className="size-6" />} title="Nothing here" body={tab === 'requests' ? 'Send a booking request from any listing.' : undefined} />}
            {groups[tab].map((x) => <BookingCard key={x.id} b={x} onChange={() => b.refetch()} />)}
          </>)}
        </div>)}
    </div>
  )
}

// ---------------- Notifications ----------------
export function Notifications() {
  const n = useNotifications(); const nav = useNavigate()
  async function open(id: string, link: string | null) { await supabase.from('notifications').update({ read_at: new Date().toISOString() }).eq('id', id); n.refetch(); if (link) nav(link) }
  async function readAll() { await supabase.from('notifications').update({ read_at: new Date().toISOString() }).is('read_at', null); n.refetch() }
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="Notifications" right={n.data?.some((x) => !x.read_at) ? <Button size="sm" variant="ghost" onClick={readAll}>Mark all read</Button> : undefined} />
      {n.isLoading ? <Spinner /> : n.data?.length === 0 ? <EmptyState icon={<Bell className="size-6" />} title="No notifications" body="Booking updates, owner replies and new matches will show up here." /> : (
        <ul className="divide-y divide-line bg-white">
          {n.data?.map((x) => (
            <li key={x.id}><button onClick={() => open(x.id, x.link)} className={cx('flex w-full gap-3 px-4 py-3 text-left', !x.read_at && 'bg-teal-50/60')}>
              <span className={cx('mt-1.5 size-2 shrink-0 rounded-full', x.read_at ? 'bg-transparent' : 'bg-teal-600')} />
              <span className="min-w-0 flex-1"><span className="block text-sm font-semibold">{x.title}</span>{x.body && <span className="block text-sm text-muted">{x.body}</span>}<span className="text-xs text-muted">{timeAgo(x.created_at)}</span></span>
            </button></li>))}
        </ul>)}
    </div>
  )
}

// ---------------- Profile ----------------
function MenuItem({ to, icon, label, onClick, danger }: { to?: string; icon: ReactNode; label: string; onClick?: () => void; danger?: boolean }) {
  const cls = cx('flex min-h-13 w-full items-center gap-3 px-4 text-left text-sm font-medium', danger && 'text-red-700')
  const inner = <><span className="[&_svg]:size-5">{icon}</span><span className="flex-1">{label}</span>{to && <ChevronRight className="size-4 text-muted" />}</>
  return <li>{to ? <Link to={to} className={cls}>{inner}</Link> : <button onClick={onClick} className={cls}>{inner}</button>}</li>
}

export function Profile() {
  const { profile, roles, signOut, session } = useAuth(); const { lang, setLang } = useT(); const nav = useNavigate(); const toast = useToast(); const settings = useSettings()
  const [del, setDel] = useState(false); const [confirmText, setConfirmText] = useState('')
  async function deleteAccount() {
    const { error } = await supabase.rpc('delete_my_account')
    if (error) return toast.err(errorMessage(error))
    await signOut(); toast.ok('Your account was deleted'); nav('/home', { replace: true })
  }
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="Profile" back={false} />
      <div className="flex items-center gap-4 p-4">
        <div className="flex size-16 items-center justify-center rounded-full bg-navy-900 text-2xl font-bold text-white">{(profile?.full_name ?? '?').slice(0, 1).toUpperCase()}</div>
        <div className="min-w-0"><p className="truncate text-lg font-bold">{profile?.full_name ?? 'Your name'}</p><p className="truncate text-sm text-muted">{session?.user.email ?? (profile?.phone && '+91 ' + profile.phone)}</p>
          <div className="mt-1 flex gap-1">{roles.map((r) => <Badge key={r} tone="navy">{r}</Badge>)}</div></div>
      </div>
      <ul className="mx-4 divide-y divide-line rounded-2xl border border-line bg-white">
        <MenuItem to="/profile/edit" icon={<UserCog />} label="Edit profile and preferences" />
        <MenuItem to="/saved" icon={<Heart />} label="My favourites" />
        <MenuItem to="/bookings" icon={<CalendarCheck />} label="My bookings and visits" />
        <MenuItem to="/saved-searches" icon={<Bookmark />} label="Saved searches" />
        <MenuItem to="/notifications" icon={<Bell />} label="Notifications" />
        <MenuItem to="/roommates" icon={<Users />} label="Roommate finder" />
      </ul>
      <ul className="mx-4 mt-4 divide-y divide-line rounded-2xl border border-line bg-white">
        {roles.includes('owner') ? <MenuItem to="/owner" icon={<LayoutDashboard />} label="Owner dashboard" /> : <MenuItem to="/owner/join" icon={<Building2 />} label="List your property" />}
        {roles.includes('admin') && <MenuItem to="/admin" icon={<ShieldCheck />} label="Admin panel" />}
        <li className="flex min-h-13 items-center gap-3 px-4 text-sm font-medium"><Globe className="size-5" /><span className="flex-1">Language</span>
          <Select aria-label="Language" value={lang} onChange={(e) => setLang(e.target.value as 'en' | 'hi')} className="min-h-9 w-auto py-0"><option value="en">English</option><option value="hi">हिंदी</option></Select></li>
        <MenuItem to="/page/help" icon={<HelpCircle />} label="Help and support" />
        <MenuItem to="/page/safety" icon={<ShieldCheck />} label="Safety guidelines" />
        <MenuItem to="/page/privacy" icon={<FileText />} label="Privacy policy" />
        <MenuItem to="/page/terms" icon={<FileText />} label="Terms and conditions" />
      </ul>
      {(settings.data?.support_phone || settings.data?.support_email) && <p className="mx-4 mt-3 text-sm text-muted">Support: {settings.data.support_phone} {settings.data.support_email}</p>}
      <ul className="mx-4 mt-4 mb-6 divide-y divide-line rounded-2xl border border-line bg-white">
        <MenuItem icon={<LogOut />} label="Log out" onClick={async () => { await signOut(); nav('/home') }} />
        <MenuItem icon={<Trash2 />} label="Delete account" danger onClick={() => setDel(true)} />
      </ul>
      <Sheet open={del} onClose={() => setDel(false)} title="Delete account">
        <div className="flex flex-col gap-4">
          <p className="text-sm">This permanently deletes your profile, favourites, saved searches, visit and booking requests, and notifications. {roles.includes('owner') && <strong>Your listings will also be deleted.</strong>} This cannot be undone.</p>
          <Field label='Type DELETE to confirm'><Input value={confirmText} onChange={(e) => setConfirmText(e.target.value)} /></Field>
          <Button variant="danger" disabled={confirmText !== 'DELETE'} onClick={deleteAccount}>Delete my account</Button>
        </div>
      </Sheet>
    </div>
  )
}

export function SavedSearches() {
  const s = useSavedSearches(); const toast = useToast()
  async function toggle(id: string, notify: boolean) { const { error } = await supabase.from('saved_searches').update({ notify }).eq('id', id); if (error) toast.err(errorMessage(error)); s.refetch() }
  async function remove(id: string) { await supabase.from('saved_searches').delete().eq('id', id); s.refetch() }
  return (
    <div className="mx-auto max-w-3xl"><TopBar title="Saved searches" />
      {s.isLoading ? <Spinner /> : s.data?.length === 0 ? <EmptyState icon={<SearchIcon className="size-6" />} title="No saved searches" body="On the search page, tap the bookmark icon to save a search and get alerts for new matches." /> : (
        <div className="flex flex-col gap-3 p-4">{s.data?.map((x) => (
          <Card key={x.id} className="flex flex-col gap-2 p-4">
            <div className="flex items-center justify-between gap-2"><Link to={searchLink(x.params)} className="font-semibold hover:underline">{x.name}</Link><Button size="sm" variant="ghost" onClick={() => remove(x.id)} aria-label="Delete saved search"><Trash2 className="size-4" /></Button></div>
            <Toggle label="Notify me about new matches" checked={x.notify} onChange={(v) => toggle(x.id, v)} />
          </Card>))}</div>)}
    </div>
  )
}

export function ContentPage() {
  const { slug = '' } = useParams(); const p = useContentPage(slug); const { lang } = useT()
  return (
    <div className="mx-auto min-h-screen max-w-3xl bg-white"><TopBar title={p.data ? (lang === 'hi' && p.data.title_hi) || p.data.title : 'Loading'} />
      {p.isLoading ? <Spinner /> : !p.data ? <EmptyState title="Page not found" /> :
        <article className="p-4 text-sm leading-relaxed whitespace-pre-line">{(lang === 'hi' && p.data.body_hi) || p.data.body}<p className="mt-6 text-xs text-muted">Updated {fmtDate(p.data.updated_at)}</p></article>}
    </div>
  )
}

// ---------------- Roommate finder (future-ready) ----------------
export function Roommates() {
  const { userId } = useAuth(); const toast = useToast(); const locs = useLocations()
  const mine = useQuery({ queryKey: ['rm-me', userId], enabled: !!userId, queryFn: () => unwrap<Record<string, unknown> | null>(supabase.from('roommate_profiles').select('*').eq('user_id', userId!).maybeSingle()) })
  const others = useQuery({ queryKey: ['rm-all', userId, mine.data?.is_visible], enabled: !!mine.data?.is_visible,
    queryFn: () => unwrap<{ user_id: string; display_name: string; budget_max: number | null; location_id: number | null; study_schedule: string | null; sharing_pref: string | null; food_pref: string | null; about: string | null }[]>(supabase.from('roommate_profiles').select('user_id,display_name,budget_max,location_id,study_schedule,sharing_pref,food_pref,about').neq('user_id', userId!).eq('is_visible', true).limit(50)) })
  const [f, setF] = useState<Record<string, string>>({})
  const val = (k: string) => f[k] ?? String(mine.data?.[k] ?? '')
  async function save(e: FormEvent) {
    e.preventDefault()
    const row = { user_id: userId, display_name: val('display_name'), budget_max: val('budget_max') ? Number(val('budget_max')) : null, location_id: val('location_id') ? Number(val('location_id')) : null,
      study_schedule: val('study_schedule') || null, sharing_pref: val('sharing_pref') || null, food_pref: val('food_pref') || null, about: val('about') || null, is_visible: f.is_visible ? f.is_visible === 'true' : !!mine.data?.is_visible }
    const { error } = await supabase.from('roommate_profiles').upsert(row)
    if (error) return toast.err(errorMessage(error)); toast.ok('Saved'); mine.refetch()
  }
  return (
    <div className="mx-auto max-w-3xl"><TopBar title="Roommate finder" sub="Early version" />
      <div className="flex flex-col gap-4 p-4">
        <p className="rounded-2xl bg-navy-50 p-4 text-sm text-navy-800">Share only general preferences. No phone numbers or addresses are shown here, and only people with a visible profile can see others. Meet in public places and tell your family.</p>
        {!userId ? <Link to="/login?next=/roommates" className="font-semibold text-teal-700">Log in to use the roommate finder</Link> : mine.isLoading ? <Spinner /> : (
          <form onSubmit={save} className="flex flex-col gap-3 rounded-2xl border border-line bg-white p-4">
            <Field label="Display name" required><Input required maxLength={40} value={val('display_name')} onChange={(e) => setF({ ...f, display_name: e.target.value })} placeholder="First name only" /></Field>
            <div className="grid grid-cols-2 gap-3">
              <Field label="Budget (₹/month)"><Input inputMode="numeric" value={val('budget_max')} onChange={(e) => setF({ ...f, budget_max: e.target.value.replace(/\D/g, '') })} /></Field>
              <Field label="Area"><Select value={val('location_id')} onChange={(e) => setF({ ...f, location_id: e.target.value })}><option value="">Any</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select></Field>
              <Field label="Study schedule"><Select value={val('study_schedule')} onChange={(e) => setF({ ...f, study_schedule: e.target.value })}><option value="">Any</option><option value="early_bird">Early bird</option><option value="night_owl">Night owl</option><option value="flexible">Flexible</option></Select></Field>
              <Field label="Sharing"><Select value={val('sharing_pref')} onChange={(e) => setF({ ...f, sharing_pref: e.target.value })}><option value="">Any</option><option value="double">Double</option><option value="triple">Triple</option><option value="entire">Flat share</option></Select></Field>
              <Field label="Food"><Select value={val('food_pref')} onChange={(e) => setF({ ...f, food_pref: e.target.value })}><option value="">Any</option><option value="veg">Veg</option><option value="non_veg">Non-veg</option></Select></Field>
            </div>
            <Field label="About you (optional)"><Textarea rows={2} maxLength={300} value={val('about')} onChange={(e) => setF({ ...f, about: e.target.value })} placeholder="Preparing for NEET, quiet, early riser" /></Field>
            <Toggle label="Show my profile to other students" checked={f.is_visible ? f.is_visible === 'true' : !!mine.data?.is_visible} onChange={(v) => setF({ ...f, is_visible: String(v) })} />
            <Button type="submit">Save</Button>
          </form>)}
        {others.data && (<>
          <h2 className="text-lg font-bold">Students looking for roommates</h2>
          {others.data.length === 0 && <p className="text-sm text-muted">No one else yet. Check back soon.</p>}
          {others.data.map((o) => (
            <Card key={o.user_id} className="p-4"><p className="font-semibold">{o.display_name}</p>
              <p className="text-sm text-muted">{[o.budget_max && `Budget ${rupees(o.budget_max)}`, locs.data?.find((l) => l.id === o.location_id)?.name, o.study_schedule?.replace('_', ' '), o.sharing_pref, o.food_pref?.replace('_', '-')].filter(Boolean).join(' · ')}</p>
              {o.about && <p className="mt-1 text-sm">{o.about}</p>}</Card>))}
          <p className="text-xs text-muted">Messaging between roommates is coming soon.</p>
        </>)}
      </div>
    </div>
  )
}
