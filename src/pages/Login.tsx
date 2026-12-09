import { Building2, GraduationCap, Mail, Smartphone } from 'lucide-react'
import { useEffect, useState, type FormEvent } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router-dom'
import { useToast } from '../components/toast'
import { Button, Field, Input, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { useSettings } from '../lib/queries'
import { errorMessage, isConfigured, supabase } from '../lib/supabase'
import { Logo } from './Start'
import { NotConfigured } from '../components/layout'

type Method = 'email' | 'phone'

export default function Login() {
  const [params] = useSearchParams()
  const next = params.get('next')
  const nav = useNavigate(); const toast = useToast()
  const { userId, roles, profile, refresh } = useAuth()
  const settings = useSettings()
  const methods = settings.data?.auth_methods ?? { email_otp: true }
  const [role, setRole] = useState<'student' | 'owner'>(params.get('role') === 'owner' ? 'owner' : 'student')
  const [method, setMethod] = useState<Method>('email')
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [phone, setPhone] = useState('')
  const [consent, setConsent] = useState(false)
  const [step, setStep] = useState<'details' | 'code'>('details')
  const [code, setCode] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => { if (methods.phone_otp && !methods.email_otp) setMethod('phone') }, [methods.phone_otp, methods.email_otp])

  // After login: add the owner role if asked, then route.
  useEffect(() => {
    if (!userId || !profile) return
    ;(async () => {
      if (role === 'owner' && !roles.includes('owner')) {
        const { error } = await supabase.rpc('become_owner'); if (error) toast.err(errorMessage(error)); await refresh(); return
      }
      if (name && !profile.full_name) { await supabase.from('profiles').update({ full_name: name.trim() }).eq('id', userId); await refresh(); return }
      if (next) nav(next, { replace: true })
      else if (role === 'owner' || (roles.includes('owner') && !roles.includes('student'))) nav('/owner', { replace: true })
      else if (!profile.onboarded) nav('/setup', { replace: true })
      else nav('/home', { replace: true })
    })()
  }, [userId, profile, roles]) // eslint-disable-line react-hooks/exhaustive-deps

  if (!isConfigured) return <NotConfigured />

  const meta = { role, full_name: name.trim() || undefined }
  const redirectTo = window.location.origin + window.location.pathname

  async function send(e?: FormEvent) {
    e?.preventDefault(); setError(null)
    if (!consent) return setError('Please accept the terms and privacy policy')
    setBusy(true)
    const res = method === 'email'
      ? await supabase.auth.signInWithOtp({ email: email.trim(), options: { shouldCreateUser: true, data: meta, emailRedirectTo: redirectTo } })
      : await supabase.auth.signInWithOtp({ phone: '+91' + phone.replace(/\D/g, '').slice(-10), options: { shouldCreateUser: true, data: meta } })
    setBusy(false)
    if (res.error) return setError(res.error.message.includes('provider') ? 'Phone login is not set up yet. Use email for now.' : errorMessage(res.error))
    setStep('code'); toast.ok(method === 'email' ? 'Code sent to your email' : 'OTP sent by SMS')
  }

  async function verify(e: FormEvent) {
    e.preventDefault(); setError(null); setBusy(true)
    const res = method === 'email'
      ? await supabase.auth.verifyOtp({ email: email.trim(), token: code.trim(), type: 'email' })
      : await supabase.auth.verifyOtp({ phone: '+91' + phone.replace(/\D/g, '').slice(-10), token: code.trim(), type: 'sms' })
    setBusy(false)
    if (res.error) setError(res.error.message.includes('expired') || res.error.message.includes('invalid') ? 'That code is wrong or has expired. Request a new one.' : errorMessage(res.error))
  }

  async function google() {
    if (!consent) return setError('Please accept the terms and privacy policy')
    const { error } = await supabase.auth.signInWithOAuth({ provider: 'google', options: { redirectTo } })
    if (error) setError(errorMessage(error))
  }

  return (
    <div className="mx-auto flex min-h-screen max-w-md flex-col bg-white px-6 pt-safe pb-safe">
      <div className="py-5"><Link to="/home" aria-label="Home"><Logo /></Link></div>
      {step === 'details' ? (
        <form onSubmit={send} className="flex flex-col gap-5">
          <div><h1 className="text-2xl font-bold text-navy-900">Log in or sign up</h1><p className="mt-1 text-sm text-muted">New here? We'll create your account.</p></div>
          <fieldset className="grid grid-cols-2 gap-3">
            <legend className="mb-2 text-sm font-medium">I am a</legend>
            {([['student', 'Student / tenant', GraduationCap], ['owner', 'Property owner', Building2]] as const).map(([id, label, Icon]) => (
              <button type="button" key={id} aria-pressed={role === id} onClick={() => setRole(id)}
                className={cx('flex min-h-20 flex-col items-center justify-center gap-1.5 rounded-2xl border-2 text-sm font-semibold', role === id ? 'border-teal-600 bg-teal-50 text-navy-900' : 'border-line text-muted')}>
                <Icon className="size-6" />{label}
              </button>
            ))}
          </fieldset>
          {methods.phone_otp && methods.email_otp && (
            <div className="grid grid-cols-2 gap-1 rounded-xl bg-canvas p-1">
              {([['email', 'Email code', Mail], ['phone', 'Mobile OTP', Smartphone]] as const).map(([id, label, Icon]) => (
                <button type="button" key={id} onClick={() => setMethod(id)} className={cx('flex min-h-10 items-center justify-center gap-2 rounded-lg text-sm font-semibold', method === id ? 'bg-white shadow-card' : 'text-muted')}><Icon className="size-4" />{label}</button>
              ))}
            </div>
          )}
          <Field label="Full name" hint="Needed when you sign up"><Input value={name} onChange={(e) => setName(e.target.value)} autoComplete="name" maxLength={80} /></Field>
          {method === 'email'
            ? <Field label="Email" required><Input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" inputMode="email" /></Field>
            : <Field label="Mobile number" required><div className="flex gap-2"><span className="flex min-h-12 items-center rounded-xl border border-line bg-canvas px-3 text-sm">+91</span>
                <Input required inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} value={phone} onChange={(e) => setPhone(e.target.value.replace(/\D/g, ''))} autoComplete="tel-national" /></div></Field>}
          <label className="flex items-start gap-3 text-sm text-muted">
            <input type="checkbox" className="mt-1 size-5 accent-teal-600" checked={consent} onChange={(e) => setConsent(e.target.checked)} />
            <span>I agree to the <Link className="font-semibold text-navy-700 underline" to="/page/terms">Terms</Link> and <Link className="font-semibold text-navy-700 underline" to="/page/privacy">Privacy policy</Link>.</span>
          </label>
          {error && <p role="alert" className="rounded-xl bg-red-50 p-3 text-sm text-red-800">{error}</p>}
          <Button size="lg" type="submit" loading={busy}>{method === 'email' ? 'Send login code' : 'Send OTP'}</Button>
          {methods.google && (<>
            <div className="flex items-center gap-3 text-xs text-muted"><span className="h-px flex-1 bg-line" />or<span className="h-px flex-1 bg-line" /></div>
            <Button type="button" variant="secondary" size="lg" onClick={google}>Continue with Google</Button>
          </>)}
          <Link to="/home" className="py-2 text-center text-sm font-semibold text-muted">Browse without logging in</Link>
        </form>
      ) : (
        <form onSubmit={verify} className="flex flex-col gap-5">
          <div><h1 className="text-2xl font-bold text-navy-900">Enter the code</h1>
            <p className="mt-1 text-sm text-muted">We sent a 6-digit code to <strong className="text-ink">{method === 'email' ? email : '+91 ' + phone}</strong>.{method === 'email' && ' You can also tap the link in the email.'}</p></div>
          <Field label="Verification code"><Input required autoFocus inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6,8}" maxLength={8} value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} className="text-center text-2xl tracking-[0.5em]" /></Field>
          {error && <p role="alert" className="rounded-xl bg-red-50 p-3 text-sm text-red-800">{error}</p>}
          <Button size="lg" type="submit" loading={busy}>Verify and continue</Button>
          <div className="flex justify-between text-sm"><button type="button" className="min-h-11 font-semibold text-navy-700" onClick={() => { setStep('details'); setCode('') }}>Change {method === 'email' ? 'email' : 'number'}</button>
            <button type="button" className="min-h-11 font-semibold text-navy-700" onClick={() => send()} disabled={busy}>Resend code</button></div>
        </form>
      )}
    </div>
  )
}
