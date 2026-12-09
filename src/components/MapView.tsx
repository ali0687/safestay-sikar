import 'leaflet/dist/leaflet.css'
import L from 'leaflet'
import { MapContainer, Marker, Popup, TileLayer, useMap } from 'react-leaflet'
import { useEffect } from 'react'
import { Link } from 'react-router-dom'
import { rupees } from '../lib/format'

export interface Pin { id: string; lat: number; lng: number; name: string; rent?: number; href?: string; kind?: 'property' | 'coaching' }
const SIKAR: [number, number] = [27.6155, 75.1460]

const icon = (label: string, kind: 'property' | 'coaching') => L.divIcon({
  className: '',
  html: kind === 'coaching'
    ? `<div style="background:#13A38B;color:#fff;border:2px solid #fff;border-radius:999px;padding:3px 8px;font:600 11px Inter,sans-serif;box-shadow:0 2px 6px rgba(0,0,0,.25);white-space:nowrap">${label}</div>`
    : `<div style="background:#0F1B3D;color:#fff;border:2px solid #fff;border-radius:10px;padding:3px 7px;font:700 12px Inter,sans-serif;box-shadow:0 2px 6px rgba(0,0,0,.25);white-space:nowrap">${label}</div>`,
  iconSize: undefined as unknown as L.PointExpression,
})

function Fit({ pins }: { pins: Pin[] }) {
  const map = useMap()
  useEffect(() => {
    if (pins.length > 1) map.fitBounds(L.latLngBounds(pins.map((p) => [p.lat, p.lng])), { padding: [40, 40], maxZoom: 16 })
    else if (pins.length === 1) map.setView([pins[0].lat, pins[0].lng], 15)
  }, [pins, map])
  return null
}

export default function MapView({ pins, height = 420, single }: { pins: Pin[]; height?: number | string; single?: boolean }) {
  const esc = (s: string) => s.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`)
  return (
    <MapContainer center={SIKAR} zoom={14} style={{ height, width: '100%' }} scrollWheelZoom={!single} className="rounded-2xl">
      <TileLayer attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>' url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
      <Fit pins={pins} />
      {pins.map((p) => (
        <Marker key={p.id} position={[p.lat, p.lng]} icon={icon(esc(p.kind === 'coaching' ? p.name : p.rent ? rupees(p.rent) : p.name), p.kind ?? 'property')}>
          {p.kind !== 'coaching' && !single && <Popup><div className="flex flex-col gap-1"><strong>{p.name}</strong>{p.rent && <span>{rupees(p.rent)}/month</span>}{p.href && <Link to={p.href}>View details</Link>}</div></Popup>}
        </Marker>
      ))}
    </MapContainer>
  )
}
