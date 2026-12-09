import { useEffect, useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router-dom'
import { listHostels, usingSampleData } from '../api'
import { fromParams, rank, type Ranked } from '../filters'
import { useT } from '../i18n'
import { AREAS } from '../places'
import { rupees } from '../safety'

export default function List() {
  const { t, lang } = useT()
  const nav = useNavigate()
  const [params] = useSearchParams()
  const search = fromParams(params)
  const [rows, setRows] = useState<Ranked[] | null>(null)
  const [err, setErr] = useState(false)
  const [empty, setEmpty] = useState(false)

  useEffect(() => {
    listHostels().then((all) => { setEmpty(all.length === 0); setRows(rank(all, search)) }).catch(() => setErr(true))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [params.toString()])

  const area = AREAS.find((a) => a.id === search.area) ?? AREAS[0]
  const areaName = lang === 'hi' ? area.nameHi : area.name

  return (
    <div className="stack">
      <div className="row">
        <button className="icon" aria-label={t('back')} onClick={() => nav(-1)}><Chevron /></button>
        <div>
          <h2 className="h-sm">{rows ? rows.length : '…'} {t(search.gender === 'girls' ? 'girlsHostels' : 'boysHostels')} {areaName}</h2>
          <div className="muted small">{t('sorted')}{usingSampleData ? ' · ' + t('sample') : ''}</div>
        </div>
      </div>
      {err && <p className="error">{t('error')}</p>}
      {rows && rows.length === 0 && <p className="muted">{empty ? t('comingSoon') : t('none')}</p>}
      {rows?.map(({ hostel: h, score, walk }) => (
        <Link key={h.id} to={`/hostel/${h.id}?area=${search.area}`} className="card">
          <div className="card-top">
            <div>
              <div className="name">{h.name}</div>
              <div className="muted small">{h.area}</div>
            </div>
            <span className={'score ' + (score >= 4 ? 'good' : score >= 3 ? 'ok' : 'low')}>{t('safety')} {score.toFixed(1)}</span>
          </div>
          <div className="facts">
            <span>{walk} {t('min')} {t('walk')}</span>
            <span>{rupees(h.pricePerMonth)}{t('perMonth')}</span>
            <span>{h.bedsVacant} {t('bedsLeft')}</span>
          </div>
          <div className="tags">
            <span className={'tag ' + (h.verifiedOn ? 'tag-ok' : 'tag-warn')}>{h.verifiedOn ? t('verified') : t('notVerified')}</span>
            {h.safety.femaleWarden && <span className="tag">{t('f_femaleWarden')}</span>}
            {h.safety.cctv && <span className="tag">CCTV</span>}
            {h.safety.biometricGate && <span className="tag">{t('f_biometric')}</span>}
          </div>
        </Link>
      ))}
    </div>
  )
}

export function Chevron() {
  return (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
      <path d="M15 6l-6 6 6 6" />
    </svg>
  )
}
