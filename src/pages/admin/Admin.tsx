import { useQuery } from '@tanstack/react-query'
import { Activity, BadgeCheck, BarChart3, Building2, CalendarCheck, ExternalLink, FileText, Flag, Inbox, LayoutGrid, MapPin, Megaphone, Settings, Star, Tags, Users, UserCheck } from 'lucide-react'
import { useState, type FormEvent, type ReactNode } from 'react'
import { Link, NavLink, Outlet, useSearchParams } from 'react-router-dom'
import { RequireRole } from '../../components/layout'
import { useToast } from '../../components/toast'
import { Badge, Button, Card, Chip, EmptyState, ErrorState, Field, Input, Select, Sheet, Spinner, Stat, Textarea, Toggle, cx } from '../../components/ui'
import { useAuth } from '../../lib/auth'
import { BOOKING_STATUS, CATEGORY, fmtDate, rupees, timeAgo, VISIT_STATUS } from '../../lib/format'
import { unwrap } from '../../lib/queries'
import { DOCS_BUCKET, errorMessage, supabase } from '../../lib/supabase'
import type { Amenity, Booking, Coaching, ListingStatus, Location, Property, Report, Review, Visit, Enquiry } from '../../lib/types'
import { STATUS } from '../owner/OwnerProperties'
import { Logo } from '../Start'

const MODULES: [string, string, ReactNode][] = [
  ['/admin', 'Overview', <BarChart3 />], ['/admin/properties', 'Properties', <Building2 />], ['/admin/owners', 'Owners', <UserCheck />], ['/admin/users', 'Users', <Users />],
  ['/admin/bookings', 'Bookings', <CalendarCheck />], ['/admin/enquiries', 'Enquiries', <Inbox />], ['/admin/reviews', 'Reviews', <Star />], ['/admin/reports', 'Reports', <Flag />],
  ['/admin/locations', 'Locations', <MapPin />], ['/admin/categories', 'Facilities', <Tags />], ['/admin/content', 'Content', <FileText />], ['/admin/settings', 'Settings', <Settings />], ['/admin/logs', 'Activity log', <Activity />],
]

export function AdminLayout() {
  return (
    <RequireRole role="admin">
      <div className="min-h-screen bg-canvas lg:flex">
        <aside className="pt-safe border-b border-line bg-white lg:sticky lg:top-0 lg:h-screen lg:w-60 lg:shrink-0 lg:overflow-y-auto lg:border-r lg:border-b-0">
          <div className="flex items-center justify-between px-4 py-3"><Logo /><Link to="/home" className="text-xs font-semibold text-muted lg:hidden">Exit</Link></div>
          <nav aria-label="Admin" className="no-scrollbar flex gap-1 overflow-x-auto px-2 pb-2 lg:flex-col lg:overflow-visible">
            {MODULES.map(([to, label, icon]) => (
              <NavLink key={to} to={to} end={to === '/admin'} className={({ isActive }) => cx('flex min-h-10 shrink-0 items-center gap-2.5 rounded-xl px-3 text-sm font-medium [&_svg]:size-4', isActive ? 'bg-navy-900 text-white' : 'text-ink hover:bg-navy-50')}>{icon}{label}</NavLink>))}
            <Link to="/home" className="mt-4 hidden min-h-10 items-center px-3 text-sm text-muted lg:flex">← Back to app</Link>
          </nav>
        </aside>
        <main className="min-w-0 flex-1 p-4 lg:p-8"><Outlet /></main>
      </div>
    </RequireRole>
  )
}

const H = ({ children, right }: { children: ReactNode; right?: ReactNode }) => <div className="mb-4 flex flex-wrap items-center justify-between gap-3"><h1 className="text-2xl font-bold text-navy-900">{children}</h1>{right}</div>
const Table = ({ head, children }: { head: string[]; children: ReactNode }) => (
  <div className="overflow-x-auto rounded-2xl border border-line bg-white"><table className="w-full min-w-[640px] text-left text-sm">
    <thead className="border-b border-line bg-canvas text-xs text-muted uppercase"><tr>{head.map((h) => <th key={h} className="px-3 py-2.5 font-semibold">{h}</th>)}</tr></thead>
    <tbody className="divide-y divide-line">{children}</tbody></table></div>)
const Td = ({ children, className }: { children?: ReactNode; className?: string }) => <td className={cx('px-3 py-2.5 align-top', className)}>{children}</td>

async function rpc(name: string, args: Record<string, unknown>, toast: ReturnType<typeof useToast>, ok: string) {
  const { error } = await supabase.rpc(name, args); if (error) { toast.err(errorMessage(error)); return false } toast.ok(ok); return true
}

// ---------------- Overview ----------------
interface Stats { users: number; students: number; owners: number; properties: number; activeProperties: number; pendingApprovals: number; verifiedProperties: number; pendingOwnerVerifications: number; enquiries: number; bookings: number; confirmedBookings: number; visits: number; openReports: number; possibleDuplicates: number; signups7d: number; enquiriesByDay: { day: string; count: number }[]; byCategory: Record<string, number>; byLocation: { name: string; count: number }[] }

function Bars({ rows }: { rows: { label: string; value: number }[] }) {
  const max = Math.max(1, ...rows.map((r) => r.value))
  return <ul className="flex flex-col gap-2">{rows.map((r) => (
    <li key={r.label} className="grid grid-cols-[7rem_1fr_2.5rem] items-center gap-2 text-sm"><span className="truncate text-muted">{r.label}</span>
      <span className="h-3 rounded-full bg-navy-50"><span className="block h-3 rounded-full bg-teal-600" style={{ width: `${(r.value / max) * 100}%` }} /></span><span className="text-right font-semibold tabular-nums">{r.value}</span></li>))}</ul>
}

export function AdminOverview() {
  const s = useQuery({ queryKey: ['admin-stats'], queryFn: () => unwrap<Stats>(supabase.rpc('admin_stats')) })
  if (s.isLoading) return <Spinner />
  if (s.error) return <ErrorState error={s.error} />
  const x = s.data!
  const max = Math.max(1, ...x.enquiriesByDay.map((d) => d.count))
  return (<>
    <H>Overview</H>
    <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-5">
      <Stat label="Registered users" value={x.users} icon={<Users className="size-5" />} />
      <Stat label="Students" value={x.students} icon={<Users className="size-5" />} />
      <Stat label="Owners" value={x.owners} icon={<UserCheck className="size-5" />} />
      <Stat label="Total properties" value={x.properties} icon={<Building2 className="size-5" />} />
      <Stat label="Active properties" value={x.activeProperties} icon={<Building2 className="size-5" />} tone="teal" />
      <Link to="/admin/properties?status=pending"><Stat label="Pending approvals" value={x.pendingApprovals} icon={<LayoutGrid className="size-5" />} tone="amber" /></Link>
      <Stat label="Verified properties" value={x.verifiedProperties} icon={<BadgeCheck className="size-5" />} tone="teal" />
      <Link to="/admin/owners"><Stat label="Owner verifications waiting" value={x.pendingOwnerVerifications} icon={<UserCheck className="size-5" />} tone="amber" /></Link>
      <Stat label="Enquiries" value={x.enquiries} icon={<Inbox className="size-5" />} />
      <Stat label="Booking requests" value={x.bookings} icon={<CalendarCheck className="size-5" />} />
      <Stat label="Confirmed bookings" value={x.confirmedBookings} icon={<CalendarCheck className="size-5" />} tone="teal" />
      <Stat label="Visit requests" value={x.visits} icon={<CalendarCheck className="size-5" />} />
      <Link to="/admin/reports"><Stat label="Open reports" value={x.openReports} icon={<Flag className="size-5" />} tone="amber" /></Link>
      <Link to="/admin/properties?dup=1"><Stat label="Possible duplicates" value={x.possibleDuplicates} icon={<LayoutGrid className="size-5" />} tone="amber" /></Link>
      <Stat label="Sign-ups, last 7 days" value={x.signups7d} icon={<Users className="size-5" />} />
    </div>
    <div className="mt-6 grid gap-4 lg:grid-cols-3">
      <Card className="p-4 lg:col-span-3"><h2 className="mb-3 font-bold">Enquiries, last 14 days</h2>
        <div className="flex h-40 items-end gap-1.5" role="img" aria-label="Enquiries per day">{x.enquiriesByDay.map((d) => (
          <div key={d.day} className="flex flex-1 flex-col items-center gap-1"><span className="text-[10px] tabular-nums text-muted">{d.count || ''}</span>
            <span className="w-full rounded-t-md bg-navy-700" style={{ height: `${(d.count / max) * 120 + 2}px` }} /><span className="text-[10px] text-muted">{new Date(d.day).getDate()}</span></div>))}</div></Card>
      <Card className="p-4"><h2 className="mb-3 font-bold">Live listings by type</h2><Bars rows={Object.entries(x.byCategory).map(([k, v]) => ({ label: CATEGORY[k as keyof typeof CATEGORY] ?? k, value: v }))} /></Card>
      <Card className="p-4 lg:col-span-2"><h2 className="mb-3 font-bold">Live listings by area</h2><Bars rows={x.byLocation.map((l) => ({ label: l.name, value: l.count }))} /></Card>
    </div>
  </>)
}

// ---------------- Properties ----------------
export function AdminProperties() {
  const toast = useToast(); const [u, setU] = useSearchParams()
  const status = u.get('status') ?? 'pending'; const dup = u.get('dup') === '1'; const [q, setQ] = useState('')
  const list = useQuery({ queryKey: ['admin-props', status, dup, q], queryFn: () => {
    let s = supabase.from('properties').select('*, locations(name)').order('created_at', { ascending: false }).limit(200)
    if (dup) s = s.not('possible_duplicate_of', 'is', null); else if (status !== 'all') s = s.eq('status', status)
    if (q) s = s.ilike('name', `%${q}%`)
    return unwrap<(Property & { locations: { name: string } | null })[]>(s)
  } })
  const [sel, setSel] = useState<Property | null>(null); const [note, setNote] = useState(''); const [until, setUntil] = useState('')
  const done = () => { setSel(null); setNote(''); list.refetch() }
  return (<>
    <H right={<form onSubmit={(e) => e.preventDefault()}><Input placeholder="Search name" value={q} onChange={(e) => setQ(e.target.value)} className="min-h-10 w-56" aria-label="Search properties" /></form>}>Properties</H>
    <div className="no-scrollbar mb-3 flex gap-2 overflow-x-auto">
      {(['pending', 'approved', 'rejected', 'paused', 'suspended', 'draft', 'all'] as const).map((s) => <Chip key={s} on={!dup && status === s} onClick={() => setU({ status: s })}>{s === 'all' ? 'All' : STATUS[s].label}</Chip>)}
      <Chip on={dup} onClick={() => setU({ dup: '1' })}>Possible duplicates</Chip>
    </div>
    {list.isLoading ? <Spinner /> : list.data?.length === 0 ? <EmptyState title="Nothing here" /> : (
      <Table head={['Property', 'Area', 'Rent', 'Status', 'Flags', '']}>
        {list.data?.map((p) => (
          <tr key={p.id}>
            <Td><Link to={`/property/${p.id}`} className="font-semibold hover:underline">{p.name}</Link><div className="text-xs text-muted">{CATEGORY[p.category]} · added {fmtDate(p.created_at)}</div></Td>
            <Td>{p.locations?.name}</Td><Td>{rupees(p.rent_min)}</Td>
            <Td><Badge tone={STATUS[p.status].tone}>{STATUS[p.status].label}</Badge></Td>
            <Td className="space-x-1">{p.is_verified && <Badge tone="teal">Verified</Badge>}{p.is_featured && <Badge tone="amber">Featured</Badge>}{p.is_demo && <Badge>Demo</Badge>}{p.possible_duplicate_of && <Link to={`/property/${p.possible_duplicate_of}`}><Badge tone="red">Duplicate?</Badge></Link>}</Td>
            <Td><Button size="sm" variant="secondary" onClick={() => { setSel(p); setUntil('') }}>Manage</Button></Td>
          </tr>))}
      </Table>)}
    <Sheet open={!!sel} onClose={() => setSel(null)} title={sel?.name ?? ''}>
      {sel && <div className="flex flex-col gap-3">
        <Link to={`/property/${sel.id}`} className="flex items-center gap-1 text-sm font-semibold text-teal-700">Open listing <ExternalLink className="size-3.5" /></Link>
        <Field label="Note to owner (shown with the status)"><Textarea rows={2} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <div className="grid grid-cols-2 gap-2">
          {(['approved', 'rejected', 'suspended', 'paused'] as ListingStatus[]).filter((s) => s !== sel.status).map((s) => (
            <Button key={s} variant={s === 'approved' ? 'accent' : s === 'rejected' || s === 'suspended' ? 'danger' : 'secondary'} onClick={async () => (await rpc('admin_set_property_status', { p_property: sel.id, p_status: s, p_note: note || null }, toast, 'Status updated')) && done()}>
              {s === 'approved' ? 'Approve' : s === 'rejected' ? 'Reject' : s === 'suspended' ? 'Suspend' : 'Pause'}</Button>))}
        </div>
        <div className="rounded-2xl border border-line p-3">
          <p className="mb-2 text-sm font-semibold">Verified badge</p>
          <p className="mb-2 text-xs text-muted">Give it only after someone from the team has checked the property in person.</p>
          <Button variant={sel.is_verified ? 'danger' : 'primary'} onClick={async () => (await rpc('admin_verify_property', { p_property: sel.id, p_verified: !sel.is_verified, p_note: note || null }, toast, sel.is_verified ? 'Badge removed' : 'Marked verified')) && done()}>
            {sel.is_verified ? 'Remove Verified badge' : 'Mark as verified'}</Button>
        </div>
        <div className="rounded-2xl border border-line p-3">
          <p className="mb-2 text-sm font-semibold">Featured {sel.featured_until && `(until ${fmtDate(sel.featured_until)})`}</p>
          <div className="flex gap-2"><Input type="date" value={until} onChange={(e) => setUntil(e.target.value)} aria-label="Featured until" />
            <Button onClick={async () => until && (await rpc('admin_set_featured', { p_property: sel.id, p_until: until + 'T23:59:59+05:30' }, toast, 'Featured')) && done()}>Feature</Button></div>
          {sel.is_featured && <Button variant="ghost" className="mt-2" onClick={async () => (await rpc('admin_set_featured', { p_property: sel.id, p_until: null }, toast, 'Removed from featured')) && done()}>Remove featured</Button>}
        </div>
        <Button variant="danger" onClick={async () => { if (!confirm('Delete this listing permanently?')) return; const { error } = await supabase.from('properties').delete().eq('id', sel.id); if (error) toast.err(errorMessage(error)); else { toast.ok('Deleted'); done() } }}>Delete listing</Button>
      </div>}
    </Sheet>
  </>)
}

// ---------------- Owners ----------------
export function AdminOwners() {
  const toast = useToast(); const [filter, setFilter] = useState('pending')
  const list = useQuery({ queryKey: ['admin-owners', filter], queryFn: () => {
    let s = supabase.from('owner_profiles').select('*, profiles!owner_profiles_user_id_fkey(full_name,email,phone,created_at,is_blocked)').order('updated_at', { ascending: false }).limit(200)
    if (filter !== 'all') s = s.eq('verification_status', filter)
    return unwrap<{ user_id: string; business_name: string | null; id_type: string | null; id_doc_path: string | null; property_doc_path: string | null; verification_status: string; verification_note: string | null; profiles: { full_name: string | null; email: string | null; phone: string | null; created_at: string; is_blocked: boolean } | null }[]>(s)
  } })
  const [note, setNote] = useState('')
  async function openDoc(path: string) {
    const { data, error } = await supabase.storage.from(DOCS_BUCKET).createSignedUrl(path, 120)
    if (error) return toast.err(errorMessage(error)); window.open(data.signedUrl, '_blank', 'noopener')
  }
  return (<>
    <H>Owners</H>
    <div className="mb-3 flex gap-2">{['pending', 'unverified', 'verified', 'rejected', 'all'].map((s) => <Chip key={s} on={filter === s} onClick={() => setFilter(s)}>{s}</Chip>)}</div>
    {list.isLoading ? <Spinner /> : list.data?.length === 0 ? <EmptyState title="No owners here" /> : (
      <div className="grid gap-3 md:grid-cols-2">{list.data?.map((o) => (
        <Card key={o.user_id} className="flex flex-col gap-2 p-4">
          <div className="flex justify-between gap-2"><div><p className="font-semibold">{o.profiles?.full_name ?? 'No name'}</p><p className="text-xs text-muted">{o.profiles?.email ?? o.profiles?.phone} · joined {fmtDate(o.profiles?.created_at)}</p>{o.business_name && <p className="text-xs">{o.business_name}</p>}</div>
            <Badge tone={o.verification_status === 'verified' ? 'teal' : o.verification_status === 'pending' ? 'amber' : o.verification_status === 'rejected' ? 'red' : 'gray'}>{o.verification_status}</Badge></div>
          <div className="flex flex-wrap gap-2 text-sm">
            {o.id_doc_path && <Button size="sm" variant="secondary" onClick={() => openDoc(o.id_doc_path!)}>View ID ({o.id_type})</Button>}
            {o.property_doc_path && <Button size="sm" variant="secondary" onClick={() => openDoc(o.property_doc_path!)}>View property proof</Button>}
          </div>
          {o.verification_status === 'pending' && (<>
            <Input placeholder="Note (required to reject)" value={note} onChange={(e) => setNote(e.target.value)} aria-label="Note" />
            <div className="flex gap-2">
              <Button size="sm" variant="accent" onClick={async () => (await rpc('admin_verify_owner', { p_user: o.user_id, p_status: 'verified', p_note: note || null }, toast, 'Owner verified')) && list.refetch()}>Verify</Button>
              <Button size="sm" variant="danger" onClick={async () => { if (!note) return toast.err('Add a note saying what to fix'); (await rpc('admin_verify_owner', { p_user: o.user_id, p_status: 'rejected', p_note: note }, toast, 'Rejected')) && list.refetch() }}>Reject</Button>
            </div></>)}
        </Card>))}</div>)}
  </>)
}

// ---------------- Users ----------------
export function AdminUsers() {
  const toast = useToast(); const { userId } = useAuth(); const [q, setQ] = useState('')
  const list = useQuery({ queryKey: ['admin-users', q], queryFn: async () => {
    let s = supabase.from('profiles').select('*').order('created_at', { ascending: false }).limit(200)
    if (q) s = s.or(`full_name.ilike.%${q.replace(/[%,()]/g, '')}%,email.ilike.%${q.replace(/[%,()]/g, '')}%,phone.ilike.%${q.replace(/[%,()]/g, '')}%`)
    const users = await unwrap<{ id: string; full_name: string | null; email: string | null; phone: string | null; is_blocked: boolean; created_at: string }[]>(s)
    const roles = await unwrap<{ user_id: string; role: string }[]>(supabase.from('user_roles').select('user_id,role').in('user_id', users.map((x) => x.id)))
    return users.map((x) => ({ ...x, roles: roles.filter((r) => r.user_id === x.id).map((r) => r.role) }))
  } })
  return (<>
    <H right={<Input placeholder="Name, email or phone" value={q} onChange={(e) => setQ(e.target.value)} className="min-h-10 w-64" aria-label="Search users" />}>Users</H>
    {list.isLoading ? <Spinner /> : (
      <Table head={['User', 'Roles', 'Joined', 'Actions']}>
        {list.data?.map((x) => (
          <tr key={x.id} className={x.is_blocked ? 'bg-red-50/50' : ''}>
            <Td><p className="font-semibold">{x.full_name ?? '—'}</p><p className="text-xs text-muted">{x.email ?? x.phone}</p></Td>
            <Td className="space-x-1">{x.roles.map((r) => <Badge key={r} tone={r === 'admin' ? 'red' : r === 'owner' ? 'navy' : 'gray'}>{r}</Badge>)}{x.is_blocked && <Badge tone="red">blocked</Badge>}</Td>
            <Td>{fmtDate(x.created_at)}</Td>
            <Td className="flex flex-wrap gap-1">{x.id !== userId && (<>
              <Button size="sm" variant={x.is_blocked ? 'secondary' : 'danger'} onClick={async () => { if (!x.is_blocked && !confirm('Block this user? Their listings will be suspended.')) return; (await rpc('admin_block_user', { p_user: x.id, p_blocked: !x.is_blocked }, toast, x.is_blocked ? 'Unblocked' : 'Blocked')) && list.refetch() }}>{x.is_blocked ? 'Unblock' : 'Block'}</Button>
              <Button size="sm" variant="ghost" onClick={async () => (await rpc('admin_set_role', { p_user: x.id, p_role: 'owner', p_grant: !x.roles.includes('owner') }, toast, 'Role updated')) && list.refetch()}>{x.roles.includes('owner') ? 'Remove owner' : 'Make owner'}</Button>
              <Button size="sm" variant="ghost" onClick={async () => { if (!x.roles.includes('admin') && !confirm('Give full admin access to this user?')) return; (await rpc('admin_set_role', { p_user: x.id, p_role: 'admin', p_grant: !x.roles.includes('admin') }, toast, 'Role updated')) && list.refetch() }}>{x.roles.includes('admin') ? 'Remove admin' : 'Make admin'}</Button>
            </>)}</Td>
          </tr>))}
      </Table>)}
  </>)
}

// ---------------- Bookings / enquiries ----------------
export function AdminBookings() {
  const [st, setSt] = useState('all')
  const list = useQuery({ queryKey: ['admin-bookings', st], queryFn: () => { let s = supabase.from('bookings').select('*, properties(name)').order('created_at', { ascending: false }).limit(300); if (st !== 'all') s = s.eq('status', st); return unwrap<Booking[]>(s) } })
  return (<>
    <H>Bookings</H>
    <div className="no-scrollbar mb-3 flex gap-2 overflow-x-auto"><Chip on={st === 'all'} onClick={() => setSt('all')}>All</Chip>{Object.entries(BOOKING_STATUS).map(([k, v]) => <Chip key={k} on={st === k} onClick={() => setSt(k)}>{k === 'accepted' ? 'Accepted' : v.label}</Chip>)}</div>
    {list.isLoading ? <Spinner /> : <Table head={['Student', 'Property', 'Move-in', 'Rent', 'Status', 'Created']}>
      {list.data?.map((b) => <tr key={b.id}><Td>{b.name}<div className="text-xs text-muted">{b.phone}</div></Td><Td><Link to={`/property/${b.property_id}`} className="hover:underline">{b.properties?.name}</Link></Td><Td>{fmtDate(b.move_in_date)}</Td><Td>{rupees(b.rent)}</Td><Td><Badge tone={BOOKING_STATUS[b.status].tone}>{b.status}</Badge></Td><Td>{timeAgo(b.created_at)}</Td></tr>)}
    </Table>}
  </>)
}

export function AdminEnquiries() {
  const [tab, setTab] = useState<'visits' | 'enquiries'>('visits')
  const v = useQuery({ queryKey: ['admin-visits'], queryFn: () => unwrap<Visit[]>(supabase.from('property_visits').select('*, properties(name,address)').order('created_at', { ascending: false }).limit(300)) })
  const e = useQuery({ queryKey: ['admin-enq'], queryFn: () => unwrap<Enquiry[]>(supabase.from('enquiries').select('*, properties(name)').order('created_at', { ascending: false }).limit(300)) })
  return (<>
    <H>Enquiries</H>
    <div className="mb-3 flex gap-2"><Chip on={tab === 'visits'} onClick={() => setTab('visits')}>Visit requests</Chip><Chip on={tab === 'enquiries'} onClick={() => setTab('enquiries')}>Contact activity</Chip></div>
    {tab === 'visits' ? (v.isLoading ? <Spinner /> : <Table head={['Student', 'Property', 'Date', 'Status']}>
      {v.data?.map((x) => <tr key={x.id}><Td>{x.name}<div className="text-xs text-muted">{x.phone}</div></Td><Td>{x.properties?.name}</Td><Td>{fmtDate(x.visit_date)} · {x.time_slot}</Td><Td><Badge tone={VISIT_STATUS[x.status].tone}>{x.status}</Badge></Td></tr>)}</Table>)
      : (e.isLoading ? <Spinner /> : <Table head={['Type', 'Property', 'When', 'Message']}>
        {e.data?.map((x) => <tr key={x.id}><Td>{x.type.replace('_', ' ')}</Td><Td>{x.properties?.name}</Td><Td>{timeAgo(x.created_at)}</Td><Td>{x.message}</Td></tr>)}</Table>)}
  </>)
}

// ---------------- Reviews / reports ----------------
export function AdminReviews() {
  const toast = useToast()
  const list = useQuery({ queryKey: ['admin-reviews'], queryFn: () => unwrap<(Review & { properties: { name: string } | null })[]>(supabase.from('reviews').select('*, properties(name)').order('created_at', { ascending: false }).limit(300)) })
  return (<>
    <H>Reviews</H>
    {list.isLoading ? <Spinner /> : list.data?.length === 0 ? <EmptyState title="No reviews yet" /> : <Table head={['Property', 'Rating', 'Comment', 'Status', '']}>
      {list.data?.map((r) => <tr key={r.id}><Td>{r.properties?.name}</Td><Td>{'★'.repeat(r.rating)}</Td><Td className="max-w-xs">{r.comment}</Td><Td><Badge tone={r.status === 'published' ? 'green' : 'gray'}>{r.status}</Badge></Td>
        <Td><Button size="sm" variant="secondary" onClick={async () => (await rpc('admin_set_review_status', { p_review: r.id, p_status: r.status === 'published' ? 'hidden' : 'published' }, toast, 'Updated')) && list.refetch()}>{r.status === 'published' ? 'Hide' : 'Publish'}</Button></Td></tr>)}
    </Table>}
  </>)
}

export function AdminReports() {
  const toast = useToast(); const [st, setSt] = useState('open')
  const list = useQuery({ queryKey: ['admin-reports', st], queryFn: () => { let s = supabase.from('reports').select('*, properties(name)').order('created_at', { ascending: false }).limit(300); if (st !== 'all') s = s.eq('status', st); return unwrap<Report[]>(s) } })
  const [sel, setSel] = useState<Report | null>(null); const [note, setNote] = useState('')
  return (<>
    <H>Reports and complaints</H>
    <div className="mb-3 flex gap-2">{['open', 'reviewing', 'resolved', 'dismissed', 'all'].map((s) => <Chip key={s} on={st === s} onClick={() => setSt(s)}>{s}</Chip>)}</div>
    {list.isLoading ? <Spinner /> : list.data?.length === 0 ? <EmptyState icon={<Flag className="size-6" />} title="No reports" /> : (
      <div className="grid gap-3 md:grid-cols-2">{list.data?.map((r) => (
        <Card key={r.id} className="flex flex-col gap-2 p-4">
          <div className="flex justify-between gap-2"><Badge tone="red">{r.reason.replace(/_/g, ' ')}</Badge><span className="text-xs text-muted">{timeAgo(r.created_at)}</span></div>
          {r.property_id && <Link to={`/property/${r.property_id}`} className="font-semibold hover:underline">{r.properties?.name ?? 'Listing'}</Link>}
          {r.details && <p className="text-sm">{r.details}</p>}
          {r.admin_note && <p className="text-xs text-muted">Note: {r.admin_note}</p>}
          <Button size="sm" variant="secondary" className="self-start" onClick={() => { setSel(r); setNote(r.admin_note ?? '') }}>Handle</Button>
        </Card>))}</div>)}
    <Sheet open={!!sel} onClose={() => setSel(null)} title="Handle report">
      {sel && <div className="flex flex-col gap-3">
        <Field label="Admin note (sent to the reporter)"><Textarea rows={3} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <div className="grid grid-cols-3 gap-2">{(['reviewing', 'resolved', 'dismissed'] as const).map((s) => <Button key={s} variant={s === 'resolved' ? 'accent' : 'secondary'} onClick={async () => (await rpc('admin_resolve_report', { p_report: sel.id, p_status: s, p_note: note || null }, toast, 'Updated')) && (setSel(null), list.refetch())}>{s}</Button>)}</div>
        {sel.property_id && <Button variant="danger" onClick={async () => { await rpc('admin_set_property_status', { p_property: sel.property_id, p_status: 'suspended', p_note: 'Suspended after a report: ' + sel.reason.replace(/_/g, ' ') }, toast, 'Listing suspended') }}>Suspend this listing</Button>}
      </div>}
    </Sheet>
  </>)
}

// ---------------- Locations, coaching, facilities ----------------
export function AdminLocations() {
  const toast = useToast()
  const locs = useQuery({ queryKey: ['admin-locs'], queryFn: () => unwrap<Location[]>(supabase.from('locations').select('*').order('sort')) })
  const coach = useQuery({ queryKey: ['admin-coach'], queryFn: () => unwrap<Coaching[]>(supabase.from('coaching_centres').select('*').order('name')) })
  const [l, setL] = useState({ name: '', name_hi: '', lat: '', lng: '' }); const [c, setC] = useState({ name: '', location_id: '', lat: '', lng: '' })
  const slug = (s: string) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')
  async function addLoc(e: FormEvent) { e.preventDefault(); const { error } = await supabase.from('locations').insert({ name: l.name, name_hi: l.name_hi || null, slug: slug(l.name), lat: l.lat ? Number(l.lat) : null, lng: l.lng ? Number(l.lng) : null, sort: (locs.data?.length ?? 0) + 1 }); if (error) return toast.err(errorMessage(error)); setL({ name: '', name_hi: '', lat: '', lng: '' }); locs.refetch() }
  async function addCoach(e: FormEvent) { e.preventDefault(); const { error } = await supabase.from('coaching_centres').insert({ name: c.name, slug: slug(c.name), location_id: c.location_id ? Number(c.location_id) : null, lat: c.lat ? Number(c.lat) : null, lng: c.lng ? Number(c.lng) : null }); if (error) return toast.err(errorMessage(error)); setC({ name: '', location_id: '', lat: '', lng: '' }); coach.refetch() }
  const tog = async (table: string, id: number, field: string, val: boolean, refetch: () => void) => { const { error } = await supabase.from(table).update({ [field]: val }).eq('id', id); if (error) toast.err(errorMessage(error)); refetch() }
  return (<>
    <H>Locations and coaching centres</H>
    <p className="mb-4 text-sm text-muted">Coordinates power distance search. Check each on Google Maps (long-press → copy coordinates).</p>
    <div className="grid gap-6 xl:grid-cols-2">
      <section className="flex flex-col gap-3"><h2 className="font-bold">Localities</h2>
        <Table head={['Name', 'Lat, lng', 'Popular', 'Active']}>{locs.data?.map((x) => <tr key={x.id}><Td>{x.name}<div className="text-xs text-muted">{x.name_hi}</div></Td><Td className="text-xs">{x.lat?.toFixed(4)}, {x.lng?.toFixed(4)}</Td>
          <Td><input type="checkbox" className="size-5 accent-teal-600" aria-label="Popular" checked={x.is_popular} onChange={(e) => tog('locations', x.id, 'is_popular', e.target.checked, locs.refetch)} /></Td>
          <Td><input type="checkbox" className="size-5 accent-teal-600" aria-label="Active" checked={x.is_active} onChange={(e) => tog('locations', x.id, 'is_active', e.target.checked, locs.refetch)} /></Td></tr>)}</Table>
        <form onSubmit={addLoc} className="grid grid-cols-2 gap-2 rounded-2xl border border-line bg-white p-3"><Input required placeholder="Name" value={l.name} onChange={(e) => setL({ ...l, name: e.target.value })} aria-label="Name" /><Input placeholder="Hindi name" value={l.name_hi} onChange={(e) => setL({ ...l, name_hi: e.target.value })} aria-label="Hindi name" />
          <Input placeholder="Latitude" value={l.lat} onChange={(e) => setL({ ...l, lat: e.target.value })} aria-label="Latitude" /><Input placeholder="Longitude" value={l.lng} onChange={(e) => setL({ ...l, lng: e.target.value })} aria-label="Longitude" /><Button type="submit" className="col-span-2">Add locality</Button></form>
      </section>
      <section className="flex flex-col gap-3"><h2 className="font-bold">Coaching centres (sample search points)</h2>
        <Table head={['Name', 'Lat, lng', 'Active']}>{coach.data?.map((x) => <tr key={x.id}><Td>{x.name}</Td><Td className="text-xs">{x.lat?.toFixed(4)}, {x.lng?.toFixed(4)}</Td>
          <Td><input type="checkbox" className="size-5 accent-teal-600" aria-label="Active" checked={x.is_active} onChange={(e) => tog('coaching_centres', x.id, 'is_active', e.target.checked, coach.refetch)} /></Td></tr>)}</Table>
        <form onSubmit={addCoach} className="grid grid-cols-2 gap-2 rounded-2xl border border-line bg-white p-3"><Input required placeholder="Name" value={c.name} onChange={(e) => setC({ ...c, name: e.target.value })} aria-label="Name" className="col-span-2" />
          <Select value={c.location_id} onChange={(e) => setC({ ...c, location_id: e.target.value })} aria-label="Locality" className="col-span-2"><option value="">Locality</option>{locs.data?.map((x) => <option key={x.id} value={x.id}>{x.name}</option>)}</Select>
          <Input required placeholder="Latitude" value={c.lat} onChange={(e) => setC({ ...c, lat: e.target.value })} aria-label="Latitude" /><Input required placeholder="Longitude" value={c.lng} onChange={(e) => setC({ ...c, lng: e.target.value })} aria-label="Longitude" /><Button type="submit" className="col-span-2">Add coaching centre</Button></form>
      </section>
    </div>
  </>)
}

export function AdminCategories() {
  const toast = useToast()
  const list = useQuery({ queryKey: ['admin-amen'], queryFn: () => unwrap<Amenity[]>(supabase.from('amenities').select('*').order('sort')) })
  const [a, setA] = useState({ id: '', label: '', label_hi: '' })
  async function add(e: FormEvent) { e.preventDefault(); const id = a.id || a.label.toLowerCase().replace(/[^a-z0-9]+/g, '_'); const { error } = await supabase.from('amenities').insert({ id, label: a.label, label_hi: a.label_hi || null, sort: (list.data?.length ?? 0) + 1 }); if (error) return toast.err(errorMessage(error)); setA({ id: '', label: '', label_hi: '' }); list.refetch() }
  return (<>
    <H>Facilities and categories</H>
    <p className="mb-4 text-sm text-muted">Property categories (Hostel, PG, Room, Flat, Apartment) are fixed in the database. Facilities can be added here.</p>
    <Table head={['ID', 'Label', 'Hindi', 'Active']}>{list.data?.map((x) => <tr key={x.id}><Td className="font-mono text-xs">{x.id}</Td><Td>{x.label}</Td><Td>{x.label_hi}</Td>
      <Td><input type="checkbox" className="size-5 accent-teal-600" aria-label="Active" checked={x.is_active} onChange={async (e) => { await supabase.from('amenities').update({ is_active: e.target.checked }).eq('id', x.id); list.refetch() }} /></Td></tr>)}</Table>
    <form onSubmit={add} className="mt-3 grid max-w-xl grid-cols-2 gap-2 rounded-2xl border border-line bg-white p-3"><Input required placeholder="Label" value={a.label} onChange={(e) => setA({ ...a, label: e.target.value })} aria-label="Label" /><Input placeholder="Hindi label" value={a.label_hi} onChange={(e) => setA({ ...a, label_hi: e.target.value })} aria-label="Hindi label" /><Button type="submit" className="col-span-2">Add facility</Button></form>
  </>)
}

// ---------------- Content, settings, logs ----------------
export function AdminContent() {
  const toast = useToast()
  const pages = useQuery({ queryKey: ['admin-pages'], queryFn: () => unwrap<{ slug: string; title: string; title_hi: string | null; body: string; body_hi: string | null }[]>(supabase.from('content_pages').select('*').order('slug')) })
  const [sel, setSel] = useState<{ slug: string; title: string; title_hi: string | null; body: string; body_hi: string | null } | null>(null)
  const [ann, setAnn] = useState({ title: '', body: '', audience: 'all' })
  async function save() { const { error } = await supabase.from('content_pages').upsert({ ...sel, updated_at: new Date().toISOString() }); if (error) return toast.err(errorMessage(error)); toast.ok('Saved'); setSel(null); pages.refetch() }
  return (<>
    <H>Content</H>
    <div className="grid gap-6 lg:grid-cols-2">
      <section className="flex flex-col gap-2"><h2 className="font-bold">Pages</h2>
        {pages.data?.map((p) => <button key={p.slug} onClick={() => setSel(p)} className="flex min-h-12 items-center justify-between rounded-xl border border-line bg-white px-4 text-left text-sm"><span>{p.title}</span><span className="font-mono text-xs text-muted">/page/{p.slug}</span></button>)}
      </section>
      <form onSubmit={async (e) => { e.preventDefault(); if (!confirm(`Send this announcement to ${ann.audience === 'all' ? 'everyone' : 'all ' + ann.audience + 's'}?`)) return; const { data, error } = await supabase.rpc('admin_announce', { p_title: ann.title, p_body: ann.body, p_audience: ann.audience }); if (error) return toast.err(errorMessage(error)); toast.ok(`Sent to ${data} users`); setAnn({ title: '', body: '', audience: 'all' }) }}
        className="flex flex-col gap-3 rounded-2xl border border-line bg-white p-4">
        <h2 className="flex items-center gap-2 font-bold"><Megaphone className="size-4" />Announcement</h2>
        <Field label="Title"><Input required maxLength={120} value={ann.title} onChange={(e) => setAnn({ ...ann, title: e.target.value })} /></Field>
        <Field label="Message"><Textarea required rows={3} maxLength={1000} value={ann.body} onChange={(e) => setAnn({ ...ann, body: e.target.value })} /></Field>
        <Field label="Send to"><Select value={ann.audience} onChange={(e) => setAnn({ ...ann, audience: e.target.value })}><option value="all">Everyone</option><option value="student">Students</option><option value="owner">Owners</option></Select></Field>
        <Button type="submit">Send in-app notification</Button>
      </form>
    </div>
    <Sheet open={!!sel} onClose={() => setSel(null)} title={sel?.title ?? ''} footer={<Button className="w-full" onClick={save}>Save page</Button>}>
      {sel && <div className="flex flex-col gap-3">
        <Field label="Title"><Input value={sel.title} onChange={(e) => setSel({ ...sel, title: e.target.value })} /></Field>
        <Field label="Body (English)"><Textarea rows={10} value={sel.body} onChange={(e) => setSel({ ...sel, body: e.target.value })} /></Field>
        <Field label="Title (Hindi)"><Input value={sel.title_hi ?? ''} onChange={(e) => setSel({ ...sel, title_hi: e.target.value })} /></Field>
        <Field label="Body (Hindi)"><Textarea rows={6} value={sel.body_hi ?? ''} onChange={(e) => setSel({ ...sel, body_hi: e.target.value })} /></Field>
      </div>}
    </Sheet>
  </>)
}

export function AdminSettings() {
  const toast = useToast()
  const s = useQuery({ queryKey: ['admin-settings'], queryFn: async () => Object.fromEntries((await unwrap<{ key: string; value: unknown }[]>(supabase.from('app_settings').select('key,value'))).map((r) => [r.key, r.value])) as Record<string, unknown> })
  const [d, setD] = useState<Record<string, unknown> | null>(null)
  const v = d ?? s.data ?? {}
  const auth = (v.auth_methods ?? {}) as Record<string, boolean>
  async function save() {
    const rows = Object.entries(v).map(([key, value]) => ({ key, value, updated_at: new Date().toISOString() }))
    const { error } = await supabase.from('app_settings').upsert(rows); if (error) return toast.err(errorMessage(error)); toast.ok('Settings saved'); setD(null); s.refetch()
  }
  if (s.isLoading) return <Spinner />
  return (<>
    <H right={<Button onClick={save} disabled={!d}>Save settings</Button>}>Settings</H>
    <div className="grid max-w-3xl gap-4">
      <Card className="flex flex-col gap-3 p-4"><h2 className="font-bold">Support contact</h2>
        <Field label="Support phone"><Input value={(v.support_phone as string) ?? ''} onChange={(e) => setD({ ...v, support_phone: e.target.value || null })} /></Field>
        <Field label="Support email"><Input value={(v.support_email as string) ?? ''} onChange={(e) => setD({ ...v, support_email: e.target.value || null })} /></Field></Card>
      <Card className="flex flex-col gap-1 p-4"><h2 className="font-bold">Login methods shown in the app</h2>
        <p className="text-xs text-muted">Turn a method on only after it is configured in Supabase → Authentication → Providers. Otherwise login will fail.</p>
        <Toggle label="Email code" checked={!!auth.email_otp} onChange={(x) => setD({ ...v, auth_methods: { ...auth, email_otp: x } })} />
        <Toggle label="Mobile OTP (needs an SMS provider)" checked={!!auth.phone_otp} onChange={(x) => setD({ ...v, auth_methods: { ...auth, phone_otp: x } })} />
        <Toggle label="Google" checked={!!auth.google} onChange={(x) => setD({ ...v, auth_methods: { ...auth, google: x } })} /></Card>
      <Card className="flex flex-col gap-3 p-4"><h2 className="font-bold">Payments</h2>
        <p className="text-sm text-muted">Online payments stay off until a real payment gateway is connected. The app never shows a payment as successful without one.</p>
        <Badge tone="amber" className="self-start">Online payments: off</Badge>
        <Field label="Payment instructions shown to students"><Input value={((v.payment_methods as string[]) ?? [])[0] ?? ''} onChange={(e) => setD({ ...v, payment_methods: [e.target.value] })} /></Field></Card>
      <Card className="flex flex-col gap-3 p-4"><h2 className="font-bold">Booking terms (short)</h2>
        <Textarea rows={3} value={(v.booking_terms as string) ?? ''} onChange={(e) => setD({ ...v, booking_terms: e.target.value })} aria-label="Booking terms" /></Card>
    </div>
  </>)
}

export function AdminLogs() {
  const list = useQuery({ queryKey: ['admin-logs'], queryFn: () => unwrap<{ id: number; admin_id: string | null; action: string; entity: string; entity_id: string | null; details: Record<string, unknown> | null; created_at: string }[]>(supabase.from('admin_activity_logs').select('*').order('created_at', { ascending: false }).limit(300)) })
  return (<>
    <H>Activity log</H>
    {list.isLoading ? <Spinner /> : list.data?.length === 0 ? <EmptyState title="No admin activity yet" /> : <Table head={['When', 'Action', 'Item', 'Details']}>
      {list.data?.map((x) => <tr key={x.id}><Td>{timeAgo(x.created_at)}</Td><Td className="font-medium">{x.action}</Td><Td className="text-xs">{x.entity} {x.entity_id?.slice(0, 8)}</Td><Td className="max-w-sm text-xs text-muted">{x.details ? JSON.stringify(x.details) : ''}</Td></tr>)}
    </Table>}
  </>)
}
