import { BadgeCheck, Building2, Home, PhoneCall } from 'lucide-react'
import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Button, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { useT } from '../lib/i18n'

export function Logo({ className, light }: { className?: string; light?: boolean }) {
  return (
    <div className={cx('flex items-center gap-2', className)}>
      <svg viewBox="0 0 40 40" className="size-9" aria-hidden>
        <rect width="40" height="40" rx="11" fill={light ? '#fff' : '#0F1B3D'} />
        <path d="M10 19.5 20 11l10 8.5V29a1 1 0 0 1-1 1h-6v-6h-6v6h-6a1 1 0 0 1-1-1z" fill={light ? '#0F1B3D' : '#fff'} />
        <circle cx="29.5" cy="12" r="4" fill="#13A38B" />
      </svg>
      <span className={cx('text-lg font-extrabold tracking-tight', light ? 'text-white' : 'text-navy-900')}>SafeStay<span className="text-teal-500"> Sikar</span></span>
    </div>
  )
}

export function Splash() {
  const nav = useNavigate(); const { ready, userId, roles } = useAuth(); const { t } = useT()
  useEffect(() => {
    if (!ready) return
    const id = setTimeout(() => {
      if (userId) nav(roles.includes('admin') ? '/admin' : roles.includes('owner') && !roles.includes('student') ? '/owner' : '/home', { replace: true })
      else nav(localStorage.getItem('ss:onboarded') ? '/home' : '/welcome', { replace: true })
    }, 900)
    return () => clearTimeout(id)
  }, [ready, userId, roles, nav])
  return (
    <div className="flex min-h-screen flex-col items-center justify-center gap-5 bg-navy-900 text-white">
      <div className="animate-pop"><Logo light className="scale-150" /></div>
      <p className="mt-4 text-sm text-navy-100">{t('Find Your Space in Sikar.')}</p>
      <div className="mt-6 h-1 w-28 overflow-hidden rounded-full bg-white/15"><div className="skeleton h-full w-full bg-transparent" /></div>
    </div>
  )
}

const SLIDES = [
  { icon: Home, title: 'Find your perfect hostel', body: 'Hostels, PGs, rooms and flats across Sikar, with rent, deposit and every extra charge shown upfront.', color: 'bg-navy-50 text-navy-700' },
  { icon: BadgeCheck, title: 'Explore verified rooms and flats', body: 'Listings are approved by our team. The Verified badge appears only after a property has been checked.', color: 'bg-teal-50 text-teal-700' },
  { icon: PhoneCall, title: 'Connect directly with owners', body: 'Call or WhatsApp the owner, book a visit and send a booking request. No brokerage.', color: 'bg-amber-50 text-amber-800' },
]

export function Onboarding() {
  const nav = useNavigate(); const { t } = useT()
  const [i, setI] = useState(0)
  const done = () => { localStorage.setItem('ss:onboarded', '1'); nav('/login', { replace: true }) }
  const s = SLIDES[i]; const Icon = s.icon
  return (
    <div className="mx-auto flex min-h-screen max-w-md flex-col bg-white px-6 pt-safe pb-safe">
      <div className="flex items-center justify-between py-4"><Logo /><button className="min-h-11 px-2 text-sm font-semibold text-muted" onClick={() => { localStorage.setItem('ss:onboarded', '1'); nav('/home', { replace: true }) }}>{t('Skip')}</button></div>
      <div className="flex flex-1 flex-col items-center justify-center gap-6 text-center" aria-live="polite">
        <div className={cx('flex size-40 items-center justify-center rounded-[2.5rem]', s.color)}><Icon className="size-20" strokeWidth={1.5} /></div>
        <h1 className="text-2xl font-bold text-navy-900">{s.title}</h1>
        <p className="max-w-xs text-base text-muted">{s.body}</p>
      </div>
      <div className="flex justify-center gap-2 py-6">{SLIDES.map((_, k) => <span key={k} className={cx('h-2 rounded-full transition-all', k === i ? 'w-6 bg-navy-900' : 'w-2 bg-navy-100')} />)}</div>
      <div className="pb-6">
        {i < SLIDES.length - 1
          ? <Button size="lg" className="w-full" onClick={() => setI(i + 1)}>{t('Next')}</Button>
          : <Button size="lg" variant="accent" className="w-full" onClick={done}>{t('Get started')}</Button>}
        <button className="mt-3 flex min-h-11 w-full items-center justify-center gap-2 text-sm font-semibold text-navy-700" onClick={() => { localStorage.setItem('ss:onboarded', '1'); nav('/login?role=owner') }}>
          <Building2 className="size-4" />I own a hostel or PG
        </button>
      </div>
    </div>
  )
}
