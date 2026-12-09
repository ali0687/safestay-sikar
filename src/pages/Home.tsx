import { ArrowRight, BadgeCheck, BedDouble, BedSingle, Building, Building2, Camera, Check, GraduationCap, Home as HomeIcon, IndianRupee, MapPin, School, Search as SearchIcon, ShieldAlert, ShieldCheck, User, UserCheck, Users } from 'lucide-react'
import { useState, type FormEvent, type ReactNode } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { BellLink } from '../components/layout'
import { PropertyCard, PropertyCardSkeleton } from '../components/PropertyCard'
import { Button, Chip, Input, Section, Select, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { useT } from '../lib/i18n'
import { useCoaching, useLocations, useSearch } from '../lib/queries'
import { searchLink } from '../lib/search'
import type { SearchParams } from '../lib/types'
import { Logo } from './Start'

const CATEGORIES: { label: string; icon: ReactNode; tone: string; p: SearchParams }[] = [
  { label: 'Girls Hostel', icon: <ShieldCheck />, tone: 'bg-rose-50 text-rose-700', p: { category: ['hostel'], gender: 'girls' } },
  { label: 'Boys Hostel', icon: <Building2 />, tone: 'bg-navy-50 text-navy-700', p: { category: ['hostel'], gender: 'boys' } },
  { label: 'PG', icon: <HomeIcon />, tone: 'bg-teal-50 text-teal-700', p: { category: ['pg'] } },
  { label: 'Single Room', icon: <BedSingle />, tone: 'bg-amber-50 text-amber-800', p: { sharing: ['single'] } },
  { label: 'Double Sharing', icon: <BedDouble />, tone: 'bg-violet-50 text-violet-700', p: { sharing: ['double'] } },
  { label: 'Flats', icon: <Building />, tone: 'bg-sky-50 text-sky-700', p: { category: ['flat', 'apartment'] } },
  { label: '1BHK', icon: <Building />, tone: 'bg-sky-50 text-sky-700', p: { category: ['flat', 'apartment'], bhk: 1 } },
  { label: '2BHK', icon: <Building />, tone: 'bg-sky-50 text-sky-700', p: { category: ['flat', 'apartment'], bhk: 2 } },
]

function Rail({ title, params, more }: { title: string; params: SearchParams; more?: SearchParams }) {
  const { t } = useT()
  const q = useSearch({ limit: 8, ...params })
  if (q.isSuccess && q.data.length === 0) return null
  return (
    <Section title={t(title)} action={<Link to={searchLink(more ?? params)} className="flex min-h-11 items-center gap-1 text-sm font-semibold text-teal-700">See all<ArrowRight className="size-4" /></Link>}>
      <div className="no-scrollbar flex snap-x snap-mandatory gap-3 overflow-x-auto px-4 pb-2">
        {q.isLoading && [0, 1, 2].map((i) => <PropertyCardSkeleton key={i} compact />)}
        {q.data?.map((p) => <div key={p.id} className="snap-start"><PropertyCard p={p} compact /></div>)}
      </div>
    </Section>
  )
}

export default function Home() {
  const { t } = useT(); const nav = useNavigate()
  const { profile, userId } = useAuth()
  const locs = useLocations(); const coaching = useCoaching()
  const [q, setQ] = useState(''); const [loc, setLoc] = useState('')
  const [budget, setBudget] = useState(profile?.budget_max ? String(profile.budget_max) : ''); const [budgetLoc, setBudgetLoc] = useState('')
  const myCoaching = profile?.coaching_centre_id ?? coaching.data?.[0]?.id

  const go = (e: FormEvent) => { e.preventDefault(); nav(searchLink({ q: q.trim() || undefined, locationId: loc ? Number(loc) : undefined })) }
  const recommended: SearchParams = {
    sort: 'recommended', availableNow: true,
    ...(profile?.budget_max ? { rentMax: profile.budget_max } : {}),
    ...(profile?.preferred_location_id ? { locationId: profile.preferred_location_id } : {}),
    ...(profile?.accommodation_type ? { category: [profile.accommodation_type] } : {}),
    ...(profile?.gender === 'female' ? { gender: 'girls' as const } : profile?.gender === 'male' ? { gender: 'boys' as const } : {}),
  }

  return (
    <div className="mx-auto max-w-3xl">
      <header className="pt-safe bg-navy-900 px-4 pb-16 text-white">
        <div className="flex min-h-14 items-center justify-between">
          <Logo light />
          <div className="flex items-center text-white [&_a]:hover:bg-white/10"><BellLink />
            <Link to={userId ? '/profile' : '/login'} aria-label="Profile" className="flex size-11 items-center justify-center rounded-full"><User className="size-5" /></Link></div>
        </div>
        <p className="mt-1 flex items-center gap-1 text-sm text-navy-100"><MapPin className="size-4" />Sikar, Rajasthan</p>
        <h1 className="mt-3 text-2xl leading-tight font-bold">{profile?.full_name ? `Hi ${profile.full_name.split(' ')[0]}, f` : 'F'}ind your space in Sikar</h1>
        <ul className="mt-3 flex flex-wrap gap-x-4 gap-y-1 text-xs text-navy-100">
          {['Full rent shown upfront', 'No brokerage', 'Visit before you pay'].map((x) => <li key={x} className="flex items-center gap-1"><Check className="size-3.5 text-teal-100" />{x}</li>)}
        </ul>
      </header>

      <form onSubmit={go} className="relative z-10 mx-4 -mt-12 flex flex-col gap-2 rounded-2xl bg-white p-3 shadow-lift">
        <label className="relative"><span className="sr-only">Search</span>
          <SearchIcon className="pointer-events-none absolute top-1/2 left-3.5 size-5 -translate-y-1/2 text-muted" />
          <Input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('Search hostels, rooms, PGs...')} className="pl-11" /></label>
        <div className="flex gap-2">
          <label className="flex-1"><span className="sr-only">Location</span>
            <Select value={loc} onChange={(e) => setLoc(e.target.value)}><option value="">All of Sikar</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select></label>
          <Button type="submit" variant="accent" className="px-6">Search</Button>
        </div>
      </form>

      <div className="mt-6 flex flex-col gap-8 pb-8">
        <div className="grid grid-cols-4 gap-2 px-4">
          {CATEGORIES.map((c) => (
            <Link key={c.label} to={searchLink(c.p)} className="flex flex-col items-center gap-1.5 rounded-2xl p-2 text-center text-xs font-medium text-ink hover:bg-white">
              <span className={cx('flex size-13 items-center justify-center rounded-2xl ring-1 ring-black/5 [&_svg]:size-6', c.tone)}>{c.icon}</span>{t(c.label)}
            </Link>
          ))}
        </div>

        <div className="no-scrollbar -mt-2 flex gap-2 overflow-x-auto px-4">
          {[['Under ₹3,000', { rentMax: 3000 }], ['Under ₹5,000', { rentMax: 5000 }], ['Under ₹8,000', { rentMax: 8000 }], [t('Food Available'), { food: true }],
            ['Wi-Fi', { amenities: ['wifi'] }], [t('AC Rooms'), { amenities: ['ac'] }], [t('Near Coaching'), { coachingId: myCoaching, maxKm: 1.5, sort: 'distance' }]]
            .map(([label, p]) => <Chip key={label as string} onClick={() => nav(searchLink(p as SearchParams))}>{label as string}</Chip>)}
        </div>

        <Link to={searchLink({ gender: 'girls', amenities: ['cctv', 'warden'], sort: 'recommended' })}
          className="mx-4 flex flex-col gap-3 rounded-3xl bg-gradient-to-br from-rose-50 to-white p-4 ring-1 ring-rose-100">
          <div className="flex items-start gap-3">
            <span className="flex size-11 shrink-0 items-center justify-center rounded-2xl bg-rose-600 text-white"><ShieldCheck className="size-6" /></span>
            <span><strong className="block text-lg leading-snug text-navy-900">{t('Safe stays for girls')}</strong>
              <span className="text-sm text-muted">{t('Girls-only places with CCTV and a warden on site, close to main roads and coaching.')}</span></span>
          </div>
          <div className="flex flex-wrap gap-2 text-xs font-medium text-rose-800">
            {[[<Camera key="c" className="size-3.5" />, 'CCTV'], [<UserCheck key="w" className="size-3.5" />, 'Warden'], [<MapPin key="m" className="size-3.5" />, 'Distance to coaching']].map(([i, l]) => (
              <span key={l as string} className="flex items-center gap-1 rounded-full bg-white px-2.5 py-1 ring-1 ring-rose-100">{i}{l}</span>))}
            <span className="ml-auto flex items-center gap-1 text-sm font-semibold text-rose-700">Show<ArrowRight className="size-4" /></span>
          </div>
        </Link>

        <section className="mx-4 flex flex-col gap-3 rounded-3xl bg-teal-50 p-4">
          <h2 className="flex items-center gap-2 text-lg font-bold text-navy-900"><GraduationCap className="size-5 text-teal-700" />{t('Find accommodation near your coaching')}</h2>
          <div className="flex flex-wrap gap-2">
            {coaching.data?.map((c) => <Chip key={c.id} onClick={() => nav(searchLink({ coachingId: c.id, maxKm: 2, sort: 'distance' }))}><School className="size-4 text-teal-700" />{c.name}</Chip>)}
          </div>
          <p className="text-xs text-muted">Institute names are sample search points based on public locations, not partnerships. Distances are approximate.</p>
        </section>

        <Rail title="Featured" params={{ featuredOnly: true }} />
        <Rail title="Recommended for you" params={recommended} />
        <Rail title="Popular hostels in Sikar" params={{ category: ['hostel'], sort: 'popular' }} />
        <Rail title="Near coaching institutes" params={{ coachingId: myCoaching, maxKm: 1.5, sort: 'distance' }} />

        <form onSubmit={(e) => { e.preventDefault(); nav(searchLink({ rentMax: Number(budget) || undefined, locationId: budgetLoc ? Number(budgetLoc) : undefined, sort: 'price_asc', availableNow: true })) }}
          className="mx-4 flex flex-col gap-3 rounded-3xl border border-line bg-white p-4 shadow-card">
          <h2 className="flex items-center gap-2 text-lg font-bold text-navy-900"><IndianRupee className="size-5 text-teal-700" />{t('Find a room under my budget')}</h2>
          <div className="grid grid-cols-2 gap-2">
            <label><span className="sr-only">Monthly budget</span><Input required inputMode="numeric" placeholder="Budget ₹/month" value={budget} onChange={(e) => setBudget(e.target.value.replace(/\D/g, '').slice(0, 6))} /></label>
            <label><span className="sr-only">Area</span><Select value={budgetLoc} onChange={(e) => setBudgetLoc(e.target.value)}><option value="">Any area</option>{locs.data?.map((l) => <option key={l.id} value={l.id}>{l.name}</option>)}</Select></label>
          </div>
          <Button type="submit">Show matching rooms</Button>
        </form>

        <Rail title="Budget-friendly rooms" params={{ rentMax: 4000, sort: 'price_asc' }} />
        <Rail title="Recently added" params={{ sort: 'recent' }} />
        <Rail title="Girls hostels" params={{ category: ['hostel', 'pg'], gender: 'girls' }} />
        <Rail title="Boys hostels" params={{ category: ['hostel', 'pg'], gender: 'boys' }} />
        <Rail title="Verified properties" params={{ verifiedOnly: true }} />

        <Section title={t('Explore popular locations')}>
          <div className="grid grid-cols-2 gap-2 px-4 sm:grid-cols-3">
            {locs.data?.map((l, i) => (
              <Link key={l.id} to={searchLink({ locationId: l.id })} className={cx('flex min-h-16 items-end rounded-2xl p-3 text-sm font-semibold text-white', ['bg-navy-900', 'bg-teal-700', 'bg-navy-700', 'bg-teal-600', 'bg-navy-500'][i % 5])}>
                <MapPin className="mr-1 size-4" />{l.name}
              </Link>
            ))}
          </div>
        </Section>

        <div className="mx-4 grid gap-3 sm:grid-cols-2">
          <Link to="/roommates" className="flex items-center gap-3 rounded-2xl border border-line bg-white p-4 shadow-card">
            <span className="flex size-11 items-center justify-center rounded-xl bg-navy-50 text-navy-700"><Users className="size-5" /></span>
            <span><strong className="block text-sm">Roommate finder</strong><span className="text-xs text-muted">Find a study-compatible roommate</span></span>
          </Link>
          <Link to="/page/safety" className="flex items-center gap-3 rounded-2xl border border-amber-200 bg-amber-50 p-4">
            <span className="flex size-11 items-center justify-center rounded-xl bg-white text-amber-800"><ShieldAlert className="size-5" /></span>
            <span><strong className="block text-sm">{t('Stay safe while renting')}</strong><span className="text-xs text-amber-900">Visit first. Never pay unverified accounts.</span></span>
          </Link>
          <Link to="/owner/join" className="flex items-center gap-3 rounded-2xl bg-navy-900 p-4 text-white sm:col-span-2">
            <span className="flex size-11 items-center justify-center rounded-xl bg-white/10"><BadgeCheck className="size-5 text-teal-100" /></span>
            <span className="flex-1"><strong className="block text-sm">Own a hostel, PG or room?</strong><span className="text-xs text-navy-100">List it free. No brokerage.</span></span><ArrowRight className="size-5" />
          </Link>
        </div>
      </div>
    </div>
  )
}
