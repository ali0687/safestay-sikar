import { useQuery } from '@tanstack/react-query'
import { BadgeCheck, BedDouble, Building2, CalendarCheck, Eye, FileCheck2, Inbox, LogOut, Phone, Plus, ShieldAlert, Upload } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { BellLink, RequireAuth } from '../../components/layout'
import { useToast } from '../../components/toast'
import { Badge, Button, Card, Field, Input, Select, Spinner, Stat, TopBar } from '../../components/ui'
import { useAuth } from '../../lib/auth'
import { unwrap } from '../../lib/queries'
import { DOCS_BUCKET, errorMessage, supabase } from '../../lib/supabase'
import { Logo } from '../Start'

export function OwnerJoin() {
  const { roles, refresh } = useAuth(); const nav = useNavigate(); const toast = useToast(); const [busy, setBusy] = useState(false)
  if (roles.includes('owner')) { nav('/owner', { replace: true }); return null }
  async function join() { setBusy(true); const { error } = await supabase.rpc('become_owner'); setBusy(false); if (error) return toast.err(errorMessage(error)); await refresh(); nav('/owner', { replace: true }) }
  return (
    <RequireAuth>
      <div className="mx-auto flex min-h-screen max-w-md flex-col gap-6 bg-white p-6">
        <Logo />
        <h1 className="text-2xl font-bold text-navy-900">List your hostel, PG, room or flat</h1>
        <ul className="flex flex-col gap-3 text-sm">
          {['Free listing. No brokerage charged to students.', 'Students call or WhatsApp you directly.', 'Accept visits and bookings from your phone.', 'Get a Verified badge after our team checks your property.'].map((x) => <li key={x} className="flex gap-2"><BadgeCheck className="size-5 shrink-0 text-teal-600" />{x}</li>)}
        </ul>
        <Button size="lg" variant="accent" loading={busy} onClick={join}>Register as an owner</Button>
      </div>
    </RequireAuth>
  )
}

interface Dash { activeProperties: number; totalProperties: number; pendingApproval: number; views: number; contactClicks: number; enquiries: number; enquiries7d: number; pendingBookings: number; confirmedBookings: number; upcomingVisits: number; availableBeds: number; verification: string }

export function OwnerDashboard() {
  const { profile } = useAuth()
  const d = useQuery({ queryKey: ['owner-dash'], queryFn: () => unwrap<Dash>(supabase.rpc('owner_dashboard')) })
  const x = d.data
  return (
    <div className="mx-auto max-w-3xl">
      <header className="pt-safe flex min-h-14 items-center justify-between bg-white px-4"><Logo /><BellLink /></header>
      <div className="flex flex-col gap-5 p-4">
        <div><p className="text-sm text-muted">Owner dashboard</p><h1 className="text-2xl font-bold text-navy-900">Namaste{profile?.full_name ? `, ${profile.full_name.split(' ')[0]}` : ''}</h1></div>
        {x && x.verification !== 'verified' && (
          <Link to="/owner/profile" className="flex items-center gap-3 rounded-2xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-950">
            <ShieldAlert className="size-5 shrink-0 text-amber-800" /><span className="flex-1">{x.verification === 'pending' ? 'Your ID verification is being reviewed.' : 'Verify your identity to build trust with students and parents.'}</span>
            {x.verification !== 'pending' && <span className="font-semibold">Verify</span>}</Link>)}
        {d.isLoading ? <Spinner /> : x && (
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
            <Stat label="Active listings" value={x.activeProperties} icon={<Building2 className="size-5" />} />
            <Stat label="Total views" value={x.views.toLocaleString('en-IN')} icon={<Eye className="size-5" />} />
            <Stat label="Contact views" value={x.contactClicks} icon={<Phone className="size-5" />} tone="teal" />
            <Stat label={`Enquiries (${x.enquiries7d} this week)`} value={x.enquiries} icon={<Inbox className="size-5" />} tone="teal" />
            <Stat label="Pending bookings" value={x.pendingBookings} icon={<CalendarCheck className="size-5" />} tone="amber" />
            <Stat label="Confirmed bookings" value={x.confirmedBookings} icon={<FileCheck2 className="size-5" />} />
            <Stat label="Upcoming visits" value={x.upcomingVisits} icon={<CalendarCheck className="size-5" />} tone="amber" />
            <Stat label="Beds available" value={x.availableBeds} icon={<BedDouble className="size-5" />} />
            <Stat label="Waiting for approval" value={x.pendingApproval} icon={<FileCheck2 className="size-5" />} />
          </div>)}
        <div className="grid gap-3 sm:grid-cols-2">
          <Link to="/owner/properties/new" className="flex min-h-14 items-center justify-center gap-2 rounded-2xl bg-teal-600 font-semibold text-white"><Plus className="size-5" />Add a property</Link>
          <Link to="/owner/bookings" className="flex min-h-14 items-center justify-center gap-2 rounded-2xl border border-line bg-white font-semibold">Review bookings</Link>
        </div>
        <Card className="p-4 text-sm text-muted"><strong className="text-ink">Featured listings</strong> are coming soon. Featured properties appear at the top of search. Ask the admin team for early access.</Card>
      </div>
    </div>
  )
}

export function OwnerProfilePage() {
  const { userId, profile, signOut } = useAuth(); const toast = useToast(); const nav = useNavigate()
  const op = useQuery({ queryKey: ['owner-profile', userId], enabled: !!userId, queryFn: () => unwrap<{ business_name: string | null; id_type: string | null; verification_status: string; verification_note: string | null } | null>(supabase.from('owner_profiles').select('*').eq('user_id', userId!).maybeSingle()) })
  const [idType, setIdType] = useState('aadhaar'); const [idFile, setIdFile] = useState<File | null>(null); const [propFile, setPropFile] = useState<File | null>(null)
  const [biz, setBiz] = useState(''); const [busy, setBusy] = useState(false)
  async function upload(f: File, kind: string) {
    const path = `${userId}/${kind}-${Date.now()}.${f.name.split('.').pop()?.toLowerCase() ?? 'jpg'}`
    const { error } = await supabase.storage.from(DOCS_BUCKET).upload(path, f, { upsert: false, contentType: f.type })
    if (error) throw error; return path
  }
  async function submit(e: FormEvent) {
    e.preventDefault(); if (!idFile) return toast.err('Choose your ID document')
    if (idFile.size > 10e6 || (propFile && propFile.size > 10e6)) return toast.err('Each file must be under 10 MB')
    setBusy(true)
    try {
      if (biz) await supabase.from('owner_profiles').update({ business_name: biz }).eq('user_id', userId!)
      const a = await upload(idFile, 'id'); const b = propFile ? await upload(propFile, 'property') : null
      const { error } = await supabase.rpc('submit_owner_verification', { p_id_type: idType, p_id_doc_path: a, p_property_doc_path: b })
      if (error) throw error
      toast.ok('Documents submitted. We will review them soon.'); op.refetch()
    } catch (err) { toast.err(errorMessage(err)) } finally { setBusy(false) }
  }
  const st = op.data?.verification_status
  return (
    <div className="mx-auto max-w-3xl"><TopBar title="Owner profile" back={false} />
      <div className="flex flex-col gap-4 p-4">
        <Card className="flex items-center justify-between gap-3 p-4"><div><p className="font-semibold">{profile?.full_name}</p><p className="text-sm text-muted">{profile?.email ?? profile?.phone}</p></div>
          <Badge tone={st === 'verified' ? 'teal' : st === 'pending' ? 'amber' : st === 'rejected' ? 'red' : 'gray'}>{st === 'verified' ? 'ID verified' : st === 'pending' ? 'Under review' : st === 'rejected' ? 'Rejected' : 'Not verified'}</Badge></Card>
        {op.data?.verification_note && <p className="rounded-xl bg-canvas p-3 text-sm"><strong>Admin note:</strong> {op.data.verification_note}</p>}
        {st !== 'verified' && st !== 'pending' && (
          <form onSubmit={submit} className="flex flex-col gap-4 rounded-2xl border border-line bg-white p-4">
            <h2 className="font-bold">Verify your identity</h2>
            <p className="text-sm text-muted">Documents are stored privately. Only our admin team can see them.</p>
            <Field label="Business or hostel name (optional)"><Input value={biz} onChange={(e) => setBiz(e.target.value)} maxLength={120} /></Field>
            <Field label="ID type"><Select value={idType} onChange={(e) => setIdType(e.target.value)}><option value="aadhaar">Aadhaar</option><option value="pan">PAN</option><option value="voter_id">Voter ID</option><option value="driving_licence">Driving licence</option><option value="passport">Passport</option></Select></Field>
            <Field label="ID document (photo or PDF)" required hint="Tip: you can mask the first 8 digits of Aadhaar"><Input type="file" accept="image/*,application/pdf" onChange={(e) => setIdFile(e.target.files?.[0] ?? null)} className="py-2" /></Field>
            <Field label="Property proof (optional)" hint="Electricity bill, registry or rent agreement"><Input type="file" accept="image/*,application/pdf" onChange={(e) => setPropFile(e.target.files?.[0] ?? null)} className="py-2" /></Field>
            <Button type="submit" loading={busy}><Upload className="size-4" />Submit for verification</Button>
          </form>)}
        <ul className="divide-y divide-line rounded-2xl border border-line bg-white">
          <li><Link to="/home" className="flex min-h-13 items-center px-4 text-sm font-medium">Switch to student view</Link></li>
          <li><Link to="/notifications" className="flex min-h-13 items-center px-4 text-sm font-medium">Notifications</Link></li>
          <li><Link to="/profile/edit" className="flex min-h-13 items-center px-4 text-sm font-medium">Edit name and phone</Link></li>
          <li><button onClick={async () => { await signOut(); nav('/home') }} className="flex min-h-13 w-full items-center gap-2 px-4 text-sm font-medium"><LogOut className="size-4" />Log out</button></li>
        </ul>
      </div>
    </div>
  )
}
