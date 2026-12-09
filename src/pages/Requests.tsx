import { CheckCircle2 } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { useToast } from '../components/toast'
import { Badge, Button, Card, Chip, EmptyState, Field, Input, Select, Spinner, Textarea, TopBar, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { SHARING, TIME_SLOTS, addDaysISO, fmtDate, rupees, todayISO } from '../lib/format'
import { useProperty, useSettings } from '../lib/queries'
import { errorMessage, supabase } from '../lib/supabase'

function Done({ title, body, to }: { title: string; body: string; to: string }) {
  return (
    <div className="flex flex-col items-center gap-4 px-6 py-16 text-center">
      <CheckCircle2 className="animate-pop size-16 text-teal-600" />
      <h1 className="text-2xl font-bold text-navy-900">{title}</h1>
      <p className="max-w-sm text-muted">{body}</p>
      <Link to={to} className="inline-flex min-h-11 items-center rounded-xl bg-navy-900 px-5 font-semibold text-white">Track status</Link>
      <Link to="/home" className="text-sm font-semibold text-muted">Back to home</Link>
    </div>
  )
}

export function ScheduleVisit() {
  const { id } = useParams(); const { profile } = useAuth(); const toast = useToast()
  const p = useProperty(id)
  const days = Array.from({ length: 10 }, (_, i) => addDaysISO(i + (new Date().getHours() >= 17 ? 1 : 0)))
  const [date, setDate] = useState(days[0]); const [slot, setSlot] = useState('11-13')
  const [name, setName] = useState(profile?.full_name ?? ''); const [phone, setPhone] = useState(profile?.phone ?? ''); const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false); const [done, setDone] = useState(false)

  if (p.isLoading) return <Spinner />
  if (!p.data || p.data.status !== 'approved') return <><TopBar title="Schedule a visit" /><EmptyState title="This listing is not taking visits" /></>
  if (done) return <Done title="Visit requested" body={`The owner of ${p.data.name} will accept or suggest another time. You'll get a notification.`} to="/bookings?tab=visits" />

  async function submit(e: FormEvent) {
    e.preventDefault(); setBusy(true)
    const { error } = await supabase.from('property_visits').insert({ property_id: id, student_id: profile!.id, visit_date: date, time_slot: slot, name: name.trim(), phone: phone.replace(/\D/g, '').slice(-10), message: message.trim() || null })
    setBusy(false); if (error) return toast.err(errorMessage(error)); setDone(true)
  }

  return (
    <div className="mx-auto min-h-screen max-w-xl bg-white">
      <TopBar title="Schedule a visit" sub={p.data.name} />
      <form onSubmit={submit} className="flex flex-col gap-5 p-4">
        <fieldset><legend className="mb-2 text-sm font-semibold">Date</legend>
          <div className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4">
            {days.map((d) => { const dt = new Date(d + 'T00:00'); return (
              <button type="button" key={d} aria-pressed={date === d} onClick={() => setDate(d)} className={cx('flex min-h-18 w-16 shrink-0 flex-col items-center justify-center rounded-2xl border text-sm', date === d ? 'border-navy-900 bg-navy-900 text-white' : 'border-line')}>
                <span className="text-xs">{dt.toLocaleDateString('en-IN', { weekday: 'short' })}</span><span className="text-lg font-bold">{dt.getDate()}</span><span className="text-xs">{dt.toLocaleDateString('en-IN', { month: 'short' })}</span></button>) })}
          </div></fieldset>
        <fieldset><legend className="mb-2 text-sm font-semibold">Time</legend>
          <div className="flex flex-wrap gap-2">{Object.entries(TIME_SLOTS).map(([k, v]) => <Chip key={k} on={slot === k} onClick={() => setSlot(k)}>{v}</Chip>)}</div></fieldset>
        <Field label="Your name" required><Input required value={name} onChange={(e) => setName(e.target.value)} maxLength={80} autoComplete="name" /></Field>
        <Field label="Mobile number" required hint="Shared with the owner so they can confirm"><Input required inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} value={phone} onChange={(e) => setPhone(e.target.value.replace(/\D/g, ''))} autoComplete="tel-national" /></Field>
        <Field label="Message (optional)"><Textarea rows={3} maxLength={1000} value={message} onChange={(e) => setMessage(e.target.value)} placeholder="E.g. I'll come with my father." /></Field>
        <Button type="submit" size="lg" variant="accent" loading={busy}>Request visit on {fmtDate(date, { day: 'numeric', month: 'short' })}</Button>
      </form>
    </div>
  )
}

export function BookingRequest() {
  const { id } = useParams(); const { profile } = useAuth(); const toast = useToast(); const nav = useNavigate()
  const p = useProperty(id); const settings = useSettings()
  const rooms = p.data?.room_types.filter((r) => r.is_available && r.available_beds > 0) ?? []
  const [room, setRoom] = useState(''); const [moveIn, setMoveIn] = useState(profile?.move_in_date ?? todayISO()); const [months, setMonths] = useState(6)
  const [name, setName] = useState(profile?.full_name ?? ''); const [phone, setPhone] = useState(profile?.phone ?? ''); const [message, setMessage] = useState('')
  const [agree, setAgree] = useState(false); const [busy, setBusy] = useState(false); const [done, setDone] = useState(false)

  if (p.isLoading) return <Spinner />
  if (!p.data || p.data.status !== 'approved') return <><TopBar title="Request booking" /><EmptyState title="This listing is not taking bookings" /></>
  if (done) return <Done title="Booking request sent" body="This is not a confirmed booking yet. The owner will accept, reject or suggest another room. After they accept, you confirm it in My bookings." to="/bookings" />
  if (rooms.length === 0) return <><TopBar title="Request booking" /><EmptyState title="No beds free right now" body="Save this listing and we'll tell you when a bed frees up." action={<Button onClick={() => nav(-1)}>Back</Button>} /></>

  const r = rooms.find((x) => x.id === room) ?? rooms[0]
  async function submit(e: FormEvent) {
    e.preventDefault(); if (!agree) return toast.err('Please accept the booking terms')
    setBusy(true)
    const { error } = await supabase.from('bookings').insert({ property_id: id, room_type_id: r.id, student_id: profile!.id, move_in_date: moveIn, duration_months: months, name: name.trim(), phone: phone.replace(/\D/g, '').slice(-10), message: message.trim() || null })
    setBusy(false); if (error) return toast.err(errorMessage(error)); setDone(true)
  }

  return (
    <div className="mx-auto min-h-screen max-w-xl bg-white">
      <TopBar title="Request booking" sub={p.data.name} />
      <form onSubmit={submit} className="flex flex-col gap-5 p-4">
        <fieldset className="flex flex-col gap-2"><legend className="mb-2 text-sm font-semibold">Room type</legend>
          {rooms.map((x) => (
            <label key={x.id} className={cx('flex cursor-pointer items-center justify-between gap-3 rounded-2xl border-2 p-3', r.id === x.id ? 'border-teal-600 bg-teal-50' : 'border-line')}>
              <span className="flex items-center gap-3"><input type="radio" name="room" className="size-5 accent-teal-600" checked={r.id === x.id} onChange={() => setRoom(x.id)} />
                <span><span className="block font-semibold">{SHARING[x.sharing]}{x.ac ? ' · AC' : ''}</span><span className="text-xs text-muted">{x.available_beds} bed{x.available_beds === 1 ? '' : 's'} free</span></span></span>
              <span className="font-bold">{rupees(x.rent)}</span>
            </label>))}
        </fieldset>
        <div className="grid grid-cols-2 gap-3">
          <Field label="Move-in date" required><Input type="date" required min={todayISO()} value={moveIn} onChange={(e) => setMoveIn(e.target.value)} /></Field>
          <Field label="Duration"><Select value={months} onChange={(e) => setMonths(Number(e.target.value))}>{[1, 3, 6, 9, 11, 12, 24].map((m) => <option key={m} value={m}>{m} month{m > 1 ? 's' : ''}</option>)}</Select></Field>
        </div>
        <Card className="p-4">
          <h2 className="mb-2 font-bold">Cost breakdown</h2>
          <dl className="flex flex-col gap-1.5 text-sm">
            <div className="flex justify-between"><dt className="text-muted">Monthly rent</dt><dd className="font-semibold">{rupees(r.rent)}</dd></div>
            <div className="flex justify-between"><dt className="text-muted">Security deposit (refundable as per owner's terms)</dt><dd className="font-semibold">{rupees(r.deposit)}</dd></div>
            {p.data.maintenance > 0 && <div className="flex justify-between"><dt className="text-muted">Maintenance</dt><dd className="font-semibold">{rupees(p.data.maintenance)}/month</dd></div>}
            {p.data.food_charge ? <div className="flex justify-between"><dt className="text-muted">Food</dt><dd className="font-semibold">{rupees(p.data.food_charge)}/month</dd></div> : null}
            <div className="flex justify-between"><dt className="text-muted">Brokerage</dt><dd className="font-semibold text-teal-700">₹0</dd></div>
            <div className="mt-1 flex justify-between border-t border-line pt-2"><dt className="font-semibold">Due at move-in</dt><dd className="text-lg font-bold">{rupees(r.rent + r.deposit + (p.data.maintenance || 0) + (p.data.food_charge || 0))}</dd></div>
          </dl>
          <p className="mt-3 flex items-center gap-2 text-xs text-muted"><Badge tone="amber">Online payment off</Badge>{settings.data?.payment_methods?.[0] ?? 'Pay the owner directly after visiting.'}</p>
        </Card>
        <Field label="Your name" required><Input required value={name} onChange={(e) => setName(e.target.value)} maxLength={80} autoComplete="name" /></Field>
        <Field label="Mobile number" required><Input required inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} value={phone} onChange={(e) => setPhone(e.target.value.replace(/\D/g, ''))} autoComplete="tel-national" /></Field>
        <Field label="Message to owner (optional)"><Textarea rows={3} maxLength={1000} value={message} onChange={(e) => setMessage(e.target.value)} /></Field>
        <label className="flex items-start gap-3 text-sm text-muted"><input type="checkbox" className="mt-1 size-5 accent-teal-600" checked={agree} onChange={(e) => setAgree(e.target.checked)} />
          <span>I understand this is a request, not a confirmed booking. I've read the <Link to="/page/booking-terms" className="font-semibold text-navy-700 underline">booking and cancellation terms</Link>.</span></label>
        <Button type="submit" size="lg" variant="accent" loading={busy}>Send booking request</Button>
      </form>
    </div>
  )
}
