import { useEffect, useState, type FormEvent } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { getHostel, getSaved, requestVisit, toggleSaved, usingSampleData } from '../api'
import { walkFrom } from '../filters'
import { useT } from '../i18n'
import { AREAS } from '../places'
import { rupees, safetyItems, safetyScore } from '../safety'
import type { Hostel } from '../types'
import { Chevron } from './List'

export default function Detail() {
  const { id = '' } = useParams()
  const [params] = useSearchParams()
  const { t, lang } = useT()
  const nav = useNavigate()
  const [h, setH] = useState<Hostel | null | undefined>(undefined)
  const [saved, setSaved] = useState(getSaved().includes(id))
  const [visitOpen, setVisitOpen] = useState(false)

  useEffect(() => { getHostel(id).then((x) => setH(x ?? null)) }, [id])

  if (h === undefined) return <p className="muted">…</p>
  if (h === null) return <p className="error">{t('error')}</p>

  const areaId = params.get('area') ?? AREAS[0].id
  const area = AREAS.find((a) => a.id === areaId) ?? AREAS[0]
  const walk = walkFrom(areaId, h)
  const score = safetyScore(h)
  const items = safetyItems(h)

  const shareText =
    `${h.name}, ${h.area}, Sikar\n` +
    `Safety ${score.toFixed(1)}/5 · ${rupees(h.pricePerMonth)}/month · ${walk} min walk to ${area.name}\n` +
    items.map((i) => (i.ok ? '✅ ' : '❌ ') + i.label).join('\n') +
    `\n\n${location.href}`

  return (
    <div className="stack">
      {h.photos.length > 0 ? (
        <div className="photos">{h.photos.map((p) => <img key={p} src={p} alt={h.name} />)}</div>
      ) : (
        <div className="photo-empty">{usingSampleData ? t('sample') : 'Photos coming soon'}</div>
      )}

      <div className="row">
        <button className="icon" aria-label={t('back')} onClick={() => nav(-1)}><Chevron /></button>
        <div style={{ flex: 1 }}>
          <h2>{h.name}</h2>
          <div className="muted small">{h.address} · {rupees(h.pricePerMonth)}{t('perMonth')}{h.messIncluded ? ' + mess' : ''}</div>
        </div>
        <button className={'save' + (saved ? ' on' : '')} aria-pressed={saved} onClick={() => setSaved(toggleSaved(h.id).includes(h.id))}>
          {saved ? t('saved') : t('save')}
        </button>
      </div>

      <section className="panel">
        <div className="panel-head"><span>{t('safetyCheck')}</span><span className={'score ' + (score >= 4 ? 'good' : score >= 3 ? 'ok' : 'low')}>{score.toFixed(1)} / 5</span></div>
        <ul className="checks">
          {items.map((i) => (
            <li key={i.key} className={i.ok ? 'ok' : 'no'}>
              <span aria-hidden="true">{i.ok ? '✓' : '✕'}</span>
              <span>{i.label}</span>
              <span className="sr-only">{i.ok ? t('yes') : t('no')}</span>
            </li>
          ))}
        </ul>
      </section>

      <section className="panel">
        <div className="panel-head"><span>{t('location')}</span></div>
        <dl className="kv">
          <dt>{t('toCoaching')} {lang === 'hi' ? area.nameHi : area.name}</dt><dd>{walk} {t('min')}</dd>
          <dt>{t('mainRoad')}</dt><dd>{h.onMainRoad ? t('yes') : t('no')}</dd>
          <dt>{t('hospital')}</dt><dd>{h.hospitalKm != null ? h.hospitalKm + ' km' : t('notChecked')}</dd>
          <dt>{t('police')}</dt><dd>{h.policeKm != null ? h.policeKm + ' km' : t('notChecked')}</dd>
        </dl>
        <a className="maplink" href={`https://www.google.com/maps/search/?api=1&query=${h.lat},${h.lng}`} target="_blank" rel="noreferrer">Google Maps ↗</a>
      </section>

      {h.amenities.length > 0 && (
        <section className="panel">
          <div className="panel-head"><span>{t('amenities')}</span></div>
          <div className="tags">{h.amenities.map((a) => <span key={a} className="tag">{a}</span>)}{h.vegOnly && <span className="tag">Veg only</span>}</div>
        </section>
      )}

      <div className="two">
        <a className="secondary" href={`https://wa.me/?text=${encodeURIComponent(shareText)}`} target="_blank" rel="noreferrer">{t('share')}</a>
        <button className="primary" onClick={() => setVisitOpen(true)}>{t('bookVisit')}</button>
      </div>
      {h.phone && <a className="secondary" href={`tel:${h.phone}`}>Call {h.phone}</a>}

      {visitOpen && <VisitForm hostel={h} onClose={() => setVisitOpen(false)} />}
    </div>
  )
}

function VisitForm({ hostel, onClose }: { hostel: Hostel; onClose: () => void }) {
  const { t } = useT()
  const [state, setState] = useState<'idle' | 'sending' | 'done' | 'error'>('idle')
  const today = new Date().toISOString().slice(0, 10)

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const f = new FormData(e.currentTarget)
    setState('sending')
    try {
      await requestVisit({
        hostelId: hostel.id, name: String(f.get('name')), phone: String(f.get('phone')),
        date: String(f.get('date')), forWhom: f.get('who') === 'child' ? 'child' : 'self',
      })
      setState('done')
    } catch { setState('error') }
  }

  return (
    <div className="sheet-backdrop" role="dialog" aria-modal="true" aria-label={t('bookVisit')}>
      <div className="sheet">
        <h3>{t('bookVisit')}: {hostel.name}</h3>
        {state === 'done' ? (
          <>
            <p>{t('visitSent')}</p>
            <button className="primary" onClick={onClose}>OK</button>
          </>
        ) : (
          <form onSubmit={submit} className="stack">
            <label>{t('yourName')}<input name="name" required autoComplete="name" /></label>
            <label>{t('phone')}<input name="phone" required type="tel" inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} autoComplete="tel-national" /></label>
            <label>{t('date')}<input name="date" required type="date" min={today} defaultValue={today} /></label>
            <fieldset>
              <legend>{t('iAm')}</legend>
              <div className="seg">
                <label className="radio"><input type="radio" name="who" value="self" defaultChecked />{t('student')}</label>
                <label className="radio"><input type="radio" name="who" value="child" />{t('parent')}</label>
              </div>
            </fieldset>
            {state === 'error' && <p className="error">{t('error')}</p>}
            <div className="two">
              <button type="button" className="secondary" onClick={onClose}>{t('cancel')}</button>
              <button className="primary" disabled={state === 'sending'}>{t('send')}</button>
            </div>
          </form>
        )}
      </div>
    </div>
  )
}
