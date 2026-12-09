import { useQuery } from '@tanstack/react-query'
import { Building2, Eye, Minus, MoreVertical, Pause, Pencil, Phone, Play, Plus, Send, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { useToast } from '../../components/toast'
import { Badge, Button, Card, EmptyState, ErrorState, IconButton, Sheet, Spinner, TopBar } from '../../components/ui'
import { useAuth } from '../../lib/auth'
import { CATEGORY, SHARING, rupees, type Tone } from '../../lib/format'
import { unwrap } from '../../lib/queries'
import { errorMessage, mediaUrl, supabase } from '../../lib/supabase'
import type { ListingStatus, PropertyFull } from '../../lib/types'

export const STATUS: Record<ListingStatus, { label: string; tone: Tone }> = {
  draft: { label: 'Draft', tone: 'gray' }, pending: { label: 'Waiting for approval', tone: 'amber' }, approved: { label: 'Live', tone: 'green' },
  rejected: { label: 'Changes needed', tone: 'red' }, paused: { label: 'Paused', tone: 'gray' }, suspended: { label: 'Suspended', tone: 'red' },
}

export function OwnerProperties() {
  const { userId } = useAuth(); const toast = useToast(); const nav = useNavigate()
  const q = useQuery({ queryKey: ['owner-props', userId], enabled: !!userId,
    queryFn: () => unwrap<PropertyFull[]>(supabase.from('properties').select('*, room_types(*), property_images(path,is_cover,sort)').eq('owner_id', userId!).order('created_at', { ascending: false })) })
  const [menu, setMenu] = useState<PropertyFull | null>(null)
  const [beds, setBeds] = useState<PropertyFull | null>(null)

  async function run(fn: () => PromiseLike<{ error: unknown }>, ok: string) {
    const { error } = await fn(); if (error) return toast.err(errorMessage(error)); toast.ok(ok); setMenu(null); q.refetch()
  }
  async function bump(roomId: string, n: number) {
    const { error } = await supabase.from('room_types').update({ available_beds: n }).eq('id', roomId)
    if (error) return toast.err(errorMessage(error))
    const fresh = await q.refetch(); setBeds(fresh.data?.find((p) => p.id === beds?.id) ?? null)
  }

  return (
    <div className="mx-auto max-w-3xl">
      <TopBar title="My properties" back={false} right={<Button size="sm" variant="accent" onClick={() => nav('/owner/properties/new')}><Plus className="size-4" />Add</Button>} />
      {q.isLoading ? <Spinner /> : q.error ? <ErrorState error={q.error} retry={() => q.refetch()} /> : q.data?.length === 0 ? (
        <EmptyState icon={<Building2 className="size-6" />} title="No properties yet" body="Add your hostel, PG, room or flat. It takes about 10 minutes." action={<Button variant="accent" onClick={() => nav('/owner/properties/new')}>Add a property</Button>} />
      ) : (
        <div className="flex flex-col gap-3 p-4">
          {q.data?.map((p) => {
            const cover = [...(p.property_images ?? [])].sort((a, b) => Number(b.is_cover) - Number(a.is_cover) || a.sort - b.sort)[0]
            return (
              <Card key={p.id} className="flex gap-3 p-3">
                <div className="size-20 shrink-0 overflow-hidden rounded-xl bg-navy-50">{cover && <img src={mediaUrl(cover.path)!} alt="" className="size-full object-cover" />}</div>
                <div className="flex min-w-0 flex-1 flex-col gap-1">
                  <div className="flex items-start justify-between gap-1"><p className="truncate font-semibold">{p.name}</p><IconButton label="Actions" className="-mt-2 -mr-2 size-9" onClick={() => setMenu(p)}><MoreVertical className="size-4" /></IconButton></div>
                  <div className="flex flex-wrap gap-1"><Badge tone={STATUS[p.status].tone}>{STATUS[p.status].label}</Badge>{p.is_verified && <Badge tone="teal">Verified</Badge>}{p.is_featured && <Badge tone="amber">Featured</Badge>}</div>
                  <p className="text-xs text-muted">{CATEGORY[p.category]} · {rupees(p.rent_min)}+ · {p.available_beds}/{p.total_beds} beds free</p>
                  <p className="flex gap-3 text-xs text-muted"><span className="flex items-center gap-1"><Eye className="size-3" />{p.views_count}</span><span className="flex items-center gap-1"><Phone className="size-3" />{p.contact_clicks}</span></p>
                  {p.status_note && <p className="text-xs text-red-700">Admin: {p.status_note}</p>}
                  <div className="mt-1 flex flex-wrap gap-2">
                    {(p.status === 'draft' || p.status === 'rejected') && <Button size="sm" variant="accent" onClick={() => nav(`/owner/properties/${p.id}/edit?step=8`)}><Send className="size-3.5" />Finish and submit</Button>}
                    {['approved', 'paused'].includes(p.status) && <Button size="sm" variant="secondary" onClick={() => setBeds(p)}>Update beds</Button>}
                  </div>
                </div>
              </Card>)
          })}
        </div>)}

      <Sheet open={!!menu} onClose={() => setMenu(null)} title={menu?.name ?? ''}>
        {menu && <div className="flex flex-col gap-2">
          <Button variant="secondary" onClick={() => nav(`/owner/properties/${menu.id}/edit`)}><Pencil className="size-4" />Edit details</Button>
          <Button variant="secondary" onClick={() => nav(`/property/${menu.id}`)}><Eye className="size-4" />Preview as students see it</Button>
          {menu.status === 'approved' && <Button variant="secondary" onClick={() => run(() => supabase.from('properties').update({ status: 'paused' }).eq('id', menu.id), 'Listing paused')}><Pause className="size-4" />Pause listing</Button>}
          {menu.status === 'paused' && <Button variant="secondary" onClick={() => run(() => supabase.from('properties').update({ status: 'approved' }).eq('id', menu.id), 'Listing is live again')}><Play className="size-4" />Resume listing</Button>}
          {['approved', 'paused'].includes(menu.status) && <Button variant="secondary" onClick={() => run(() => supabase.rpc('mark_property_full', { p_property: menu.id }), 'Marked fully occupied')}>Mark fully occupied</Button>}
          <p className="px-1 pt-2 text-xs text-muted">Changing the name, address, map location, type or gender sends the listing back for approval.</p>
          <Button variant="danger" onClick={() => confirm('Delete this listing permanently? Bookings and enquiries for it will be removed.') && run(() => supabase.from('properties').delete().eq('id', menu.id), 'Listing deleted')}><Trash2 className="size-4" />Delete listing</Button>
        </div>}
      </Sheet>

      <Sheet open={!!beds} onClose={() => setBeds(null)} title="Available beds">
        <div className="flex flex-col gap-3">
          {beds?.room_types.map((r) => (
            <div key={r.id} className="flex items-center justify-between gap-3 rounded-2xl border border-line p-3">
              <div><p className="font-semibold">{SHARING[r.sharing]}{r.ac ? ' · AC' : ''}</p><p className="text-xs text-muted">{r.total_beds} beds total</p></div>
              <div className="flex items-center gap-2">
                <IconButton label="One fewer" className="border border-line" disabled={r.available_beds <= 0} onClick={() => bump(r.id, r.available_beds - 1)}><Minus className="size-4" /></IconButton>
                <span className="w-8 text-center text-lg font-bold tabular-nums" aria-live="polite">{r.available_beds}</span>
                <IconButton label="One more" className="border border-line" disabled={r.available_beds >= r.total_beds} onClick={() => bump(r.id, r.available_beds + 1)}><Plus className="size-4" /></IconButton>
              </div>
            </div>))}
          <p className="text-xs text-muted">Students never see a full room as available. Students who saved this listing get a notification when beds free up.</p>
          <Link to={`/owner/properties/${beds?.id}/edit?step=2`} className="text-sm font-semibold text-teal-700">Change room types or totals</Link>
        </div>
      </Sheet>
    </div>
  )
}
