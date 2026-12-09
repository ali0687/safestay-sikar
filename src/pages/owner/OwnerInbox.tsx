import { useQuery } from '@tanstack/react-query'
import { CalendarCheck, Eye, Inbox, MessageCircle, Phone } from 'lucide-react'
import { useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { useToast } from '../../components/toast'
import { Badge, Button, Card, EmptyState, ErrorState, Field, LinkButton, Select, Sheet, Spinner, Tabs, Textarea, TopBar } from '../../components/ui'
import { useAuth } from '../../lib/auth'
import { BOOKING_STATUS, SHARING, TIME_SLOTS, VISIT_STATUS, fmtDate, rupees, telHref, timeAgo, todayISO, waHref } from '../../lib/format'
import { unwrap, useOwnerEnquiries } from '../../lib/queries'
import { errorMessage, supabase } from '../../lib/supabase'
import type { Booking, RoomType, Visit } from '../../lib/types'

const ENQ = { contact_reveal: { label: 'Viewed your number', icon: Eye }, call_click: { label: 'Tapped call', icon: Phone }, whatsapp_click: { label: 'Tapped WhatsApp', icon: MessageCircle }, message: { label: 'Message', icon: MessageCircle } }

function NoteSheet({ title, open, onClose, onSubmit, children }: { title: string; open: boolean; onClose: () => void; onSubmit: (note: string) => Promise<void>; children?: React.ReactNode }) {
  const [note, setNote] = useState(''); const [busy, setBusy] = useState(false)
  return (
    <Sheet open={open} onClose={onClose} title={title}>
      <div className="flex flex-col gap-3">{children}
        <Field label="Note to the student (optional)"><Textarea rows={3} maxLength={1000} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <Button loading={busy} onClick={async () => { setBusy(true); await onSubmit(note.trim()); setBusy(false); setNote('') }}>Send</Button>
      </div>
    </Sheet>
  )
}

export function OwnerEnquiries() {
  const { userId } = useAuth(); const toast = useToast()
  const [u, setU] = useSearchParams(); const tab = (u.get('tab') ?? 'visits') as 'visits' | 'enquiries'
  const enq = useOwnerEnquiries()
  const visits = useQuery({ queryKey: ['owner-visits', userId], enabled: !!userId,
    queryFn: () => unwrap<Visit[]>(supabase.from('property_visits').select('*, properties(name,address)').eq('owner_id', userId!).order('visit_date', { ascending: true })) })
  const [sheet, setSheet] = useState<{ v: Visit; action: 'accept' | 'reject' } | null>(null)
  async function act(id: string, action: string, note?: string) {
    const { error } = await supabase.rpc('visit_action', { p_visit: id, p_action: action, p_note: note || null })
    if (error) return toast.err(errorMessage(error)); toast.ok('Updated. The student has been notified.'); setSheet(null); visits.refetch()
  }
  const upcoming = visits.data?.filter((v) => v.visit_date >= todayISO() && ['requested', 'accepted'].includes(v.status)) ?? []
  const other = visits.data?.filter((v) => !upcoming.includes(v)).reverse() ?? []
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="Enquiries" back={false} />
      <Tabs value={tab} onChange={(t) => setU({ tab: t })} items={[{ id: 'visits', label: 'Visit requests', count: upcoming.filter((v) => v.status === 'requested').length }, { id: 'enquiries', label: 'Contact activity' }]} />
      {tab === 'visits' ? (visits.isLoading ? <Spinner /> : visits.error ? <ErrorState error={visits.error} /> : (
        <div className="flex flex-col gap-3 p-4">
          {visits.data?.length === 0 && <EmptyState icon={<CalendarCheck className="size-6" />} title="No visit requests yet" />}
          {[...upcoming, ...other].map((v) => (
            <Card key={v.id} className="flex flex-col gap-2 p-4">
              <div className="flex items-start justify-between gap-2"><div><p className="font-semibold">{v.name}</p><p className="text-xs text-muted">{v.properties?.name}</p></div><Badge tone={VISIT_STATUS[v.status].tone}>{VISIT_STATUS[v.status].label}</Badge></div>
              <p className="text-sm"><strong>{fmtDate(v.visit_date, { weekday: 'short', day: 'numeric', month: 'short' })}</strong> · {TIME_SLOTS[v.time_slot]}</p>
              {v.message && <p className="rounded-xl bg-canvas p-2.5 text-sm">“{v.message}”</p>}
              <div className="flex flex-wrap gap-2">
                <LinkButton variant="secondary" className="min-h-9" href={telHref(v.phone)}><Phone className="size-4" />Call</LinkButton>
                <LinkButton variant="whatsapp" className="min-h-9" href={waHref(v.phone, `Hi ${v.name}, about your visit to ${v.properties?.name}:`)} target="_blank" rel="noreferrer"><MessageCircle className="size-4" />WhatsApp</LinkButton>
                {v.status === 'requested' && <Button size="sm" variant="accent" onClick={() => setSheet({ v, action: 'accept' })}>Accept</Button>}
                {['requested', 'accepted'].includes(v.status) && <Button size="sm" variant="danger" onClick={() => setSheet({ v, action: 'reject' })}>Decline</Button>}
                {v.status === 'accepted' && v.visit_date <= todayISO() && <Button size="sm" variant="secondary" onClick={() => act(v.id, 'complete')}>Mark visited</Button>}
              </div>
            </Card>))}
        </div>)) : (enq.isLoading ? <Spinner /> : (
        <div className="flex flex-col gap-2 p-4">
          {enq.data?.length === 0 && <EmptyState icon={<Inbox className="size-6" />} title="No contact activity yet" body="When a student views your number or taps call/WhatsApp, it shows here." />}
          {enq.data?.map((e) => { const I = ENQ[e.type].icon; return (
            <div key={e.id} className="flex items-start gap-3 rounded-2xl border border-line bg-white p-3">
              <span className="flex size-9 shrink-0 items-center justify-center rounded-xl bg-navy-50 text-navy-700"><I className="size-4" /></span>
              <div className="min-w-0 flex-1"><p className="text-sm font-semibold">{ENQ[e.type].label}</p><p className="text-xs text-muted">{e.properties?.name} · {timeAgo(e.created_at)}</p>{e.message && <p className="mt-1 text-sm">{e.message}</p>}</div>
            </div>) })}
        </div>))}
      <NoteSheet title={sheet?.action === 'accept' ? 'Accept visit' : 'Decline visit'} open={!!sheet} onClose={() => setSheet(null)} onSubmit={(note) => act(sheet!.v.id, sheet!.action, note)} />
    </div>
  )
}

export function OwnerBookings() {
  const { userId } = useAuth(); const toast = useToast()
  const [u, setU] = useSearchParams(); const tab = (u.get('tab') ?? 'new') as 'new' | 'accepted' | 'confirmed' | 'closed'
  const q = useQuery({ queryKey: ['owner-bookings', userId], enabled: !!userId,
    queryFn: () => unwrap<Booking[]>(supabase.from('bookings').select('*, properties(name,category,address), room_types!bookings_room_type_id_fkey(sharing,ac)').eq('owner_id', userId!).order('created_at', { ascending: false })) })
  const [sheet, setSheet] = useState<{ b: Booking; action: string } | null>(null)
  const [room, setRoom] = useState('')
  const rooms = useQuery({ queryKey: ['rooms', sheet?.b.property_id], enabled: sheet?.action === 'suggest_room',
    queryFn: () => unwrap<RoomType[]>(supabase.from('room_types').select('*').eq('property_id', sheet!.b.property_id).gt('available_beds', 0)) })
  async function act(b: Booking, action: string, note?: string, roomId?: string) {
    const { error } = await supabase.rpc('booking_action', { p_booking: b.id, p_action: action, p_note: note || null, p_room: roomId || null })
    if (error) return toast.err(errorMessage(error)); toast.ok('Updated. The student has been notified.'); setSheet(null); q.refetch()
  }
  const all = q.data ?? []
  const groups = { new: all.filter((b) => ['pending', 'visit_scheduled'].includes(b.status)), accepted: all.filter((b) => b.status === 'accepted'),
    confirmed: all.filter((b) => b.status === 'confirmed'), closed: all.filter((b) => ['rejected', 'cancelled', 'completed'].includes(b.status)) }
  const titles: Record<string, string> = { accept: 'Accept booking', reject: 'Reject booking', schedule_visit: 'Ask to visit first', suggest_room: 'Suggest another room', mark_unavailable: 'Mark room unavailable', complete: 'Mark stay completed' }
  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="Bookings" back={false} />
      <Tabs value={tab} onChange={(t) => setU({ tab: t })} items={[{ id: 'new', label: 'New', count: groups.new.length }, { id: 'accepted', label: 'Waiting for student', count: groups.accepted.length }, { id: 'confirmed', label: 'Confirmed', count: groups.confirmed.length }, { id: 'closed', label: 'Closed' }]} />
      {q.isLoading ? <Spinner /> : q.error ? <ErrorState error={q.error} /> : (
        <div className="flex flex-col gap-3 p-4">
          {groups[tab].length === 0 && <EmptyState icon={<CalendarCheck className="size-6" />} title="No bookings here" />}
          {groups[tab].map((b) => (
            <Card key={b.id} className="flex flex-col gap-2 p-4">
              <div className="flex items-start justify-between gap-2"><div><p className="font-semibold">{b.name}</p><p className="text-xs text-muted">{b.properties?.name} · {timeAgo(b.created_at)}</p></div><Badge tone={BOOKING_STATUS[b.status].tone}>{b.status === 'accepted' ? 'Accepted' : BOOKING_STATUS[b.status].label}</Badge></div>
              <p className="text-sm">{b.room_types ? SHARING[b.room_types.sharing] + (b.room_types.ac ? ' · AC' : '') : ''} · from <strong>{fmtDate(b.move_in_date)}</strong> · {b.duration_months} months · {rupees(b.rent)}/month</p>
              {b.message && <p className="rounded-xl bg-canvas p-2.5 text-sm">“{b.message}”</p>}
              {b.suggested_room_type_id && <p className="text-xs text-teal-700">You suggested another room. Waiting for the student.</p>}
              <div className="flex flex-wrap gap-2">
                <LinkButton variant="secondary" className="min-h-9" href={telHref(b.phone)}><Phone className="size-4" />Call</LinkButton>
                <LinkButton variant="whatsapp" className="min-h-9" href={waHref(b.phone, `Hi ${b.name}, about your booking request for ${b.properties?.name}:`)} target="_blank" rel="noreferrer"><MessageCircle className="size-4" />WhatsApp</LinkButton>
                {['pending', 'visit_scheduled'].includes(b.status) && <Button size="sm" variant="accent" onClick={() => setSheet({ b, action: 'accept' })}>Accept</Button>}
                {['pending', 'visit_scheduled', 'accepted'].includes(b.status) && <Button size="sm" variant="danger" onClick={() => setSheet({ b, action: 'reject' })}>Reject</Button>}
              </div>
              {['pending', 'visit_scheduled'].includes(b.status) && <div className="flex flex-wrap gap-2">
                {b.status === 'pending' && <Button size="sm" variant="ghost" onClick={() => setSheet({ b, action: 'schedule_visit' })}>Ask to visit first</Button>}
                <Button size="sm" variant="ghost" onClick={() => { setRoom(''); setSheet({ b, action: 'suggest_room' }) }}>Suggest another room</Button>
                <Button size="sm" variant="ghost" onClick={() => setSheet({ b, action: 'mark_unavailable' })}>Mark unavailable</Button></div>}
              {b.status === 'confirmed' && <Button size="sm" variant="secondary" className="self-start" onClick={() => setSheet({ b, action: 'complete' })}>Mark stay completed</Button>}
            </Card>))}
          <p className="text-xs text-muted">A booking is confirmed only after you accept and the student confirms. Confirming reserves one bed automatically.</p>
        </div>)}
      <NoteSheet title={sheet ? titles[sheet.action] : ''} open={!!sheet} onClose={() => setSheet(null)}
        onSubmit={async (note) => { if (sheet!.action === 'suggest_room' && !room) { toast.err('Choose a room'); return } await act(sheet!.b, sheet!.action, note, room) }}>
        {sheet?.action === 'suggest_room' && <Field label="Room to suggest"><Select value={room} onChange={(e) => setRoom(e.target.value)}><option value="">Choose…</option>
          {rooms.data?.filter((r) => r.id !== sheet.b.room_type_id).map((r) => <option key={r.id} value={r.id}>{SHARING[r.sharing]}{r.ac ? ' · AC' : ''} · {rupees(r.rent)} · {r.available_beds} free</option>)}</Select></Field>}
        {sheet?.action === 'mark_unavailable' && <p className="text-sm text-muted">This rejects the request and sets the room type's available beds to 0.</p>}
      </NoteSheet>
    </div>
  )
}
