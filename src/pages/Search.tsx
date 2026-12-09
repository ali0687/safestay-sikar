import { BookmarkPlus, List, Map as MapIcon, Search as SearchIcon, SlidersHorizontal, X } from 'lucide-react'
import { lazy, Suspense, useMemo, useState, type FormEvent } from 'react'
import { useNavigate, useSearchParams } from 'react-router-dom'
import FilterSheet from '../components/FilterSheet'
import { PropertyCard, PropertyCardSkeleton } from '../components/PropertyCard'
import { useToast } from '../components/toast'
import { Button, EmptyState, ErrorState, IconButton, Input, Select, Spinner, cx } from '../components/ui'
import { useAuth } from '../lib/auth'
import { CATEGORY } from '../lib/format'
import { useCoaching, useLocations, useSearch } from '../lib/queries'
import { countFilters, fromQuery, toQuery } from '../lib/search'
import { errorMessage, supabase } from '../lib/supabase'
import type { SearchParams } from '../lib/types'

const MapView = lazy(() => import('../components/MapView'))
const PAGE = 20

export default function Search() {
  const [u, setU] = useSearchParams(); const nav = useNavigate(); const toast = useToast(); const { userId } = useAuth()
  const params = useMemo(() => fromQuery(u), [u])
  const [pages, setPages] = useState(1)
  const [view, setView] = useState<'list' | 'map'>('list')
  const [open, setOpen] = useState(false)
  const [q, setQ] = useState(params.q ?? '')
  const coaching = useCoaching(); const locs = useLocations()
  const res = useSearch({ ...params, limit: view === 'map' ? 60 : PAGE * pages, offset: 0 })
  const total = res.data?.[0]?.total_count ?? 0
  const apply = (p: SearchParams) => { setPages(1); setU(toQuery(p)) }
  const nFilters = countFilters(params)

  const title = [
    params.category?.map((c) => CATEGORY[c]).join(', '),
    params.coachingId && 'near ' + (coaching.data?.find((c) => c.id === params.coachingId)?.name ?? 'coaching'),
    params.locationId && !params.coachingId && 'in ' + (locs.data?.find((l) => l.id === params.locationId)?.name ?? ''),
  ].filter(Boolean).join(' ')

  async function saveSearch() {
    if (!userId) return nav('/login?next=' + encodeURIComponent('/search?' + u.toString()))
    const name = (title || params.q || 'My search').slice(0, 80)
    const { error } = await supabase.from('saved_searches').insert({ user_id: userId, name, params, notify: true })
    if (error) toast.err(errorMessage(error)); else toast.ok('Search saved. We\'ll notify you about new matches.')
  }

  const submit = (e: FormEvent) => { e.preventDefault(); apply({ ...params, q: q.trim() || undefined }) }

  return (
    <div className="mx-auto max-w-3xl">
      <div className="pt-safe sticky top-0 z-30 border-b border-line bg-white/95 backdrop-blur">
        <form onSubmit={submit} className="flex items-center gap-2 px-3 pt-3">
          <label className="relative flex-1"><span className="sr-only">Search</span>
            <SearchIcon className="pointer-events-none absolute top-1/2 left-3 size-5 -translate-y-1/2 text-muted" />
            <Input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Name, area or landmark" className="min-h-11 pr-10 pl-10" />
            {q && <button type="button" aria-label="Clear text" onClick={() => { setQ(''); apply({ ...params, q: undefined }) }} className="absolute top-1/2 right-1 flex size-9 -translate-y-1/2 items-center justify-center text-muted"><X className="size-4" /></button>}
          </label>
          <Button type="button" variant="secondary" onClick={() => setOpen(true)} className="relative">
            <SlidersHorizontal className="size-4" /><span className="hidden sm:inline">Filters</span>
            {nFilters > 0 && <span className="absolute -top-1.5 -right-1.5 flex size-5 items-center justify-center rounded-full bg-teal-600 text-[11px] text-white">{nFilters}</span>}
          </Button>
        </form>
        <div className="flex items-center gap-2 px-3 py-2">
          <p className="min-w-0 flex-1 truncate text-sm text-muted" aria-live="polite">{res.isFetching && !res.data ? 'Searching…' : `${total} ${total === 1 ? 'property' : 'properties'}${title ? ' · ' + title : ''}`}</p>
          <label><span className="sr-only">Sort</span>
            <Select value={params.sort ?? 'recommended'} onChange={(e) => apply({ ...params, sort: e.target.value as SearchParams['sort'] })} className="min-h-9 w-auto py-0 text-sm">
              <option value="recommended">Recommended</option><option value="price_asc">Price: low to high</option><option value="price_desc">Price: high to low</option>
              <option value="recent">Recently added</option><option value="popular">Most popular</option>{params.coachingId && <option value="distance">Nearest</option>}
            </Select></label>
          <IconButton label={view === 'list' ? 'Map view' : 'List view'} onClick={() => setView(view === 'list' ? 'map' : 'list')} className="border border-line">{view === 'list' ? <MapIcon className="size-5" /> : <List className="size-5" />}</IconButton>
          <IconButton label="Save this search" onClick={saveSearch} className="border border-line"><BookmarkPlus className="size-5" /></IconButton>
        </div>
        {nFilters > 0 && <div className="px-3 pb-2"><button className="text-xs font-semibold text-teal-700" onClick={() => apply({ q: params.q, sort: params.sort })}>Clear all filters</button></div>}
      </div>

      {res.error ? <ErrorState error={new Error(errorMessage(res.error))} retry={() => res.refetch()} /> :
        view === 'map' ? (
          <div className="p-3"><Suspense fallback={<Spinner />}>
            <MapView height="calc(100vh - 220px)" pins={[
              ...(res.data ?? []).filter((p) => p.lat).map((p) => ({ id: p.id, lat: p.lat!, lng: p.lng!, name: p.name, rent: p.rent_min, href: `/property/${p.id}` })),
              ...(coaching.data ?? []).filter((c) => c.lat && (!params.coachingId || c.id === params.coachingId)).map((c) => ({ id: 'c' + c.id, lat: c.lat!, lng: c.lng!, name: c.name, kind: 'coaching' as const })),
            ]} />
          </Suspense><p className="mt-2 text-xs text-muted">Locations are approximate. Tap a price to open the listing.</p></div>
        ) : (
          <div className="grid gap-4 p-4 sm:grid-cols-2">
            {res.isLoading && [0, 1, 2, 3].map((i) => <PropertyCardSkeleton key={i} />)}
            {res.data?.map((p) => <PropertyCard key={p.id} p={p} />)}
            {res.isSuccess && res.data.length === 0 && (
              <div className="sm:col-span-2"><EmptyState icon={<SearchIcon className="size-6" />} title="No properties match" body="Try a higher budget, a wider distance or fewer facilities."
                action={<Button variant="secondary" onClick={() => apply({})}>Clear search</Button>} /></div>)}
            {res.data && res.data.length < total && (
              <Button variant="secondary" className={cx('sm:col-span-2')} loading={res.isFetching} onClick={() => setPages(pages + 1)}>Load more</Button>)}
          </div>
        )}
      <FilterSheet open={open} onClose={() => setOpen(false)} value={params} onApply={apply} />
    </div>
  )
}
