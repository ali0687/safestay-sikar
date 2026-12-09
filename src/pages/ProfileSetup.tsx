import { useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router-dom'
import { useToast } from '../components/toast'
import { Button, Field, Input, Select, TopBar } from '../components/ui'
import { useAuth } from '../lib/auth'
import { CATEGORY, todayISO } from '../lib/format'
import { useCoaching, useLocations } from '../lib/queries'
import { errorMessage, supabase } from '../lib/supabase'
import type { Category } from '../lib/types'

export function ProfileForm({ onDone, submitLabel, setup }: { onDone: () => void; submitLabel: string; setup?: boolean }) {
  const { profile, userId, refresh } = useAuth(); const toast = useToast()
  const locs = useLocations(); const coaching = useCoaching()
  const [f, setF] = useState({
    full_name: profile?.full_name ?? '', phone: profile?.phone ?? '', gender: profile?.gender ?? '',
    coaching_centre_id: profile?.coaching_centre_id?.toString() ?? '', preferred_location_id: profile?.preferred_location_id?.toString() ?? '',
    budget_max: profile?.budget_max?.toString() ?? '', accommodation_type: profile?.accommodation_type ?? '', move_in_date: profile?.move_in_date ?? '',
  })
  const [busy, setBusy] = useState(false)
  const set = (k: keyof typeof f) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value })

  async function save(e: FormEvent, skip = false) {
    e.preventDefault(); setBusy(true)
    const row = skip ? { onboarded: true, full_name: f.full_name.trim() || null } : {
      full_name: f.full_name.trim() || null, phone: f.phone.replace(/\D/g, '').slice(-10) || null, gender: f.gender || null,
      coaching_centre_id: f.coaching_centre_id ? Number(f.coaching_centre_id) : null,
      preferred_location_id: f.preferred_location_id ? Number(f.preferred_location_id) : null,
      budget_max: f.budget_max ? Number(f.budget_max) : null, accommodation_type: (f.accommodation_type || null) as Category | null,
      move_in_date: f.move_in_date || null, onboarded: true,
    }
    const { error } = await supabase.from('profiles').update(row).eq('id', userId!)
    setBusy(false)
    if (error) return toast.err(errorMessage(error))
    await refresh(); toast.ok('Profile saved'); onDone()
  }

  return (
    <form onSubmit={save} className="mx-auto flex max-w-xl flex-col gap-4 p-4">
      <Field label="Full name" required><Input required value={f.full_name} onChange={set('full_name')} maxLength={80} autoComplete="name" /></Field>
      <Field label="Mobile number" hint="Owners see this only when you send them a request"><Input inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} value={f.phone} onChange={(e) => setF({ ...f, phone: e.target.value.replace(/\D/g, '') })} autoComplete="tel-national" /></Field>
      <Field label="Gender (optional)"><Select value={f.gender} onChange={set('gender')}><option value="">Prefer not to say</option><option value="female">Female</option><option value="male">Male</option><option value="other">Other</option></Select></Field>
      <Field label="Coaching institute"><Select value={f.coaching_centre_id} onChange={set('coaching_centre_id')}><option value="">Not decided yet</option>{coaching.data?.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select></Field>
      <Field label="Preferred area"><Select value={f.preferred_location_id} onChange={set('preferred_location_id')}><option value="">Any area</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select></Field>
      <div className="grid grid-cols-2 gap-3">
        <Field label="Monthly budget (₹)"><Input inputMode="numeric" value={f.budget_max} onChange={(e) => setF({ ...f, budget_max: e.target.value.replace(/\D/g, '').slice(0, 6) })} placeholder="5000" /></Field>
        <Field label="Looking for"><Select value={f.accommodation_type} onChange={set('accommodation_type')}><option value="">Anything</option>{Object.entries(CATEGORY).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</Select></Field>
      </div>
      <Field label="Move-in date"><Input type="date" min={todayISO()} value={f.move_in_date} onChange={set('move_in_date')} /></Field>
      <Button size="lg" type="submit" loading={busy}>{submitLabel}</Button>
      {setup && <Button type="button" variant="ghost" onClick={(e) => save(e as unknown as FormEvent, true)}>Skip for now</Button>}
    </form>
  )
}

export default function ProfileSetup() {
  const nav = useNavigate()
  return (
    <div className="min-h-screen bg-white">
      <TopBar title="Tell us what you need" sub="We'll show better matches. Everything here is optional except your name." back={false} />
      <ProfileForm setup submitLabel="Save and continue" onDone={() => nav('/home', { replace: true })} />
    </div>
  )
}

export function EditProfile() {
  const nav = useNavigate()
  return <div className="min-h-screen bg-white"><TopBar title="Edit profile" /><ProfileForm submitLabel="Save changes" onDone={() => nav('/profile')} /></div>
}
