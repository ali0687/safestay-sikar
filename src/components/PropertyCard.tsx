import { BadgeCheck, Camera, Heart, MapPin, ShieldCheck, Star, Utensils, Wifi, Snowflake, Users } from 'lucide-react'
import { Link, useLocation, useNavigate } from 'react-router-dom'
import { useAuth } from '../lib/auth'
import { CATEGORY, GENDER, SHARING_SHORT, km, rupees } from '../lib/format'
import { useT } from '../lib/i18n'
import { useFavouriteIds, useToggleFavourite } from '../lib/queries'
import { mediaUrl } from '../lib/supabase'
import type { SearchRow } from '../lib/types'
import { Badge, Skeleton, cx } from './ui'

export function FavButton({ id, className }: { id: string; className?: string }) {
  const { userId } = useAuth(); const nav = useNavigate(); const loc = useLocation()
  const favs = useFavouriteIds(); const toggle = useToggleFavourite()
  const on = !!favs.data?.has(id)
  return (
    <button type="button" aria-pressed={on} aria-label={on ? 'Remove from saved' : 'Save'}
      onClick={(e) => { e.preventDefault(); e.stopPropagation(); if (!userId) return nav('/login?next=' + encodeURIComponent(loc.pathname + loc.search)); toggle.mutate({ id, on: !on }) }}
      className={cx('flex size-10 items-center justify-center rounded-full bg-white/95 shadow-card', className)}>
      <Heart className={cx('size-5', on ? 'fill-red-500 text-red-500' : 'text-navy-900')} />
    </button>
  )
}

export function PropertyCard({ p, compact }: { p: SearchRow; compact?: boolean }) {
  const { t } = useT()
  const img = mediaUrl(p.cover_path)
  const full = p.available_beds <= 0
  return (
    <Link to={`/property/${p.id}`} className={cx('group flex shrink-0 flex-col overflow-hidden rounded-2xl border border-line bg-white shadow-card transition-shadow hover:shadow-lift', compact ? 'w-72' : 'w-full')}>
      <div className="relative aspect-[16/10] bg-navy-50">
        {img && <img src={img} alt="" loading="lazy" className="size-full object-cover" />}
        <div className="absolute top-2 left-2 flex flex-wrap gap-1">
          {p.is_featured && <Badge tone="amber" className="shadow-card">{t('Featured')}</Badge>}
          {p.is_verified && <Badge tone="teal" className="bg-white shadow-card"><BadgeCheck className="size-3.5" />{t('Verified')}</Badge>}
          {p.is_demo && <Badge tone="gray" className="bg-white/95 shadow-card">{t('Demo listing')}</Badge>}
        </div>
        <FavButton id={p.id} className="absolute top-2 right-2" />
        <div className="absolute bottom-2 left-2">
          <Badge tone={full ? 'red' : 'green'} className="shadow-card">{full ? t('Full') : `${p.available_beds} ${p.available_beds === 1 ? 'bed' : 'beds'} free`}</Badge>
        </div>
      </div>
      <div className="flex flex-1 flex-col gap-2 p-3.5">
        <div className="flex items-start justify-between gap-2">
          <div className="min-w-0">
            <p className="text-xs font-medium text-teal-700">{CATEGORY[p.category]} · {GENDER[p.gender]}</p>
            <h3 className="truncate font-semibold text-ink">{p.name}</h3>
          </div>
          {p.rating_count > 0 && <span className="flex shrink-0 items-center gap-0.5 text-sm font-semibold"><Star className="size-4 fill-amber-400 text-amber-400" />{p.rating_avg}</span>}
        </div>
        <p className="flex items-center gap-1 text-sm text-muted"><MapPin className="size-3.5 shrink-0" aria-hidden />
          <span className="truncate">{p.location_name ?? p.address}{p.distance_km != null && ` · ${km(p.distance_km)} away`}</span></p>
        <div className="flex flex-wrap gap-1.5 text-xs text-muted">
          {p.sharing_types.slice(0, 3).map((s) => <span key={s} className="flex items-center gap-1 rounded-md bg-canvas px-1.5 py-0.5"><Users className="size-3" aria-hidden />{SHARING_SHORT[s]}</span>)}
          {p.food_included && <span className="flex items-center gap-1 rounded-md bg-canvas px-1.5 py-0.5"><Utensils className="size-3" aria-hidden />Food</span>}
          {p.amenity_ids.includes('wifi') && <span className="flex items-center gap-1 rounded-md bg-canvas px-1.5 py-0.5"><Wifi className="size-3" aria-hidden />Wi-Fi</span>}
          {p.amenity_ids.includes('cctv') && <span className="flex items-center gap-1 rounded-md bg-rose-50 px-1.5 py-0.5 text-rose-700"><Camera className="size-3" aria-hidden />CCTV</span>}
          {p.amenity_ids.includes('warden') && <span className="flex items-center gap-1 rounded-md bg-rose-50 px-1.5 py-0.5 text-rose-700"><ShieldCheck className="size-3" aria-hidden />Warden</span>}
          {p.amenity_ids.includes('ac') && <span className="flex items-center gap-1 rounded-md bg-canvas px-1.5 py-0.5"><Snowflake className="size-3" aria-hidden />AC</span>}
        </div>
        <div className="mt-auto flex items-end justify-between gap-2 border-t border-line pt-2.5">
          <div><span className="text-lg font-bold text-navy-900">{rupees(p.rent_min)}</span><span className="text-xs text-muted"> /month{p.rent_max > p.rent_min ? ' onwards' : ''}</span></div>
          <span className="text-sm font-semibold text-teal-700 group-hover:underline">{t('View details')}</span>
        </div>
      </div>
    </Link>
  )
}

export function PropertyCardSkeleton({ compact }: { compact?: boolean }) {
  return (
    <div className={cx('shrink-0 overflow-hidden rounded-2xl border border-line bg-white', compact ? 'w-72' : 'w-full')}>
      <Skeleton className="aspect-[16/10] rounded-none" />
      <div className="flex flex-col gap-2 p-3.5"><Skeleton className="h-3 w-24" /><Skeleton className="h-4 w-48" /><Skeleton className="h-3 w-40" /><Skeleton className="mt-2 h-6 w-28" /></div>
    </div>
  )
}
