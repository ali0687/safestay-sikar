import { Bell, Building2, CalendarCheck, Heart, Home, Inbox, LayoutDashboard, Search, Shield, User } from 'lucide-react'
import type { ReactNode } from 'react'
import { Navigate, NavLink, Outlet, useLocation } from 'react-router-dom'
import { useAuth } from '../lib/auth'
import { useT } from '../lib/i18n'
import { useNotifications } from '../lib/queries'
import { isConfigured } from '../lib/supabase'
import type { Role } from '../lib/types'
import { EmptyState, Spinner, cx } from './ui'

function BottomNav({ items }: { items: { to: string; label: string; icon: ReactNode; end?: boolean }[] }) {
  return (
    <nav aria-label="Main" className="pb-safe fixed inset-x-0 bottom-0 z-40 border-t border-line bg-white/95 backdrop-blur">
      <div className="mx-auto grid max-w-3xl" style={{ gridTemplateColumns: `repeat(${items.length}, minmax(0, 1fr))` }}>
        {items.map((i) => (
          <NavLink key={i.to} to={i.to} end={i.end}
            className={({ isActive }) => cx('flex min-h-15 flex-col items-center justify-center gap-0.5 text-[11px] font-medium', isActive ? 'text-navy-900' : 'text-muted')}>
            {({ isActive }) => (<>
              <span className={cx('flex h-7 w-12 items-center justify-center rounded-full transition-colors', isActive && 'bg-teal-50 text-teal-700')}>{i.icon}</span>
              {i.label}
            </>)}
          </NavLink>
        ))}
      </div>
    </nav>
  )
}

export function StudentLayout() {
  const { t } = useT()
  return (
    <div className="min-h-screen pb-20">
      <Outlet />
      <BottomNav items={[
        { to: '/home', label: t('Home'), icon: <Home className="size-5" /> },
        { to: '/search', label: t('Search'), icon: <Search className="size-5" /> },
        { to: '/saved', label: t('Saved'), icon: <Heart className="size-5" /> },
        { to: '/bookings', label: t('Bookings'), icon: <CalendarCheck className="size-5" /> },
        { to: '/profile', label: t('Profile'), icon: <User className="size-5" /> },
      ]} />
    </div>
  )
}

export function OwnerLayout() {
  const { t } = useT()
  return (
    <RequireRole role="owner">
      <div className="min-h-screen pb-20">
        <Outlet />
        <BottomNav items={[
          { to: '/owner', label: t('Dashboard'), icon: <LayoutDashboard className="size-5" />, end: true },
          { to: '/owner/properties', label: t('My properties'), icon: <Building2 className="size-5" /> },
          { to: '/owner/enquiries', label: t('Enquiries'), icon: <Inbox className="size-5" /> },
          { to: '/owner/bookings', label: t('Bookings'), icon: <CalendarCheck className="size-5" /> },
          { to: '/owner/profile', label: t('Profile'), icon: <User className="size-5" /> },
        ]} />
      </div>
    </RequireRole>
  )
}

export function NotConfigured() {
  return <EmptyState icon={<Shield className="size-6" />} title="Database not connected" body="Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY, then rebuild. See README." />
}

export function RequireAuth({ children }: { children: ReactNode }) {
  const { ready, userId, profile } = useAuth(); const loc = useLocation()
  if (!isConfigured) return <NotConfigured />
  if (!ready) return <Spinner className="py-24" />
  if (!userId) return <Navigate to={'/login?next=' + encodeURIComponent(loc.pathname + loc.search)} replace />
  if (profile?.is_blocked) return <EmptyState icon={<Shield className="size-6" />} title="Account blocked" body="Your account was blocked by the admin team. Contact support if you think this is a mistake." />
  return <>{children}</>
}

export function RequireRole({ role, children }: { role: Role; children: ReactNode }) {
  const { roles, ready, userId } = useAuth()
  return (
    <RequireAuth>
      {ready && userId && !roles.includes(role)
        ? (role === 'owner' ? <Navigate to="/owner/join" replace /> : <EmptyState icon={<Shield className="size-6" />} title="Not allowed" body="This area is for admins only." />)
        : children}
    </RequireAuth>
  )
}

export function BellLink() {
  const { userId } = useAuth(); const n = useNotifications()
  const unread = n.data?.filter((x) => !x.read_at).length ?? 0
  return (
    <NavLink to={userId ? '/notifications' : '/login'} aria-label={`Notifications${unread ? `, ${unread} unread` : ''}`} className="relative flex size-11 items-center justify-center rounded-full hover:bg-navy-50">
      <Bell className="size-5" />
      {unread > 0 && <span className="absolute top-1.5 right-1.5 flex min-w-4 items-center justify-center rounded-full bg-red-600 px-1 text-[10px] font-bold text-white">{unread > 9 ? '9+' : unread}</span>}
    </NavLink>
  )
}
