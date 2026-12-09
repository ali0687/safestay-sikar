import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useT, type Key } from '../i18n'
import { AREAS } from '../places'
import { FILTERS, toParams, type FilterKey } from '../filters'
import type { Gender } from '../types'

const BUDGETS = [6000, 7000, 8000, 10000]

export default function Home() {
  const { t, lang } = useT()
  const nav = useNavigate()
  const [area, setArea] = useState(AREAS[0].id)
  const [gender, setGender] = useState<Gender>('girls')
  const [filters, setFilters] = useState<FilterKey[]>(['femaleWarden', 'cctv'])
  const [maxPrice, setMaxPrice] = useState<number | null>(null)

  const shown = FILTERS.filter((f) => gender === 'girls' || f !== 'femaleWarden')
  const toggle = (f: FilterKey) => setFilters((x) => (x.includes(f) ? x.filter((y) => y !== f) : [...x, f]))

  const go = () => {
    const f = filters.filter((x) => shown.includes(x))
    nav('/hostels?' + toParams({ area, gender, filters: f, maxPrice }))
  }

  return (
    <div className="stack">
      <h1>{t('heroTitle')}</h1>

      <fieldset>
        <legend>{t('area')}</legend>
        <div className="chips">
          {AREAS.map((a) => (
            <button key={a.id} className={'chip' + (area === a.id ? ' on' : '')} aria-pressed={area === a.id} onClick={() => setArea(a.id)}>
              {lang === 'hi' ? a.nameHi : a.name}
            </button>
          ))}
        </div>
      </fieldset>

      <fieldset>
        <legend>{t('hostelFor')}</legend>
        <div className="seg">
          {(['girls', 'boys'] as Gender[]).map((g) => (
            <button key={g} className={gender === g ? 'on' : ''} aria-pressed={gender === g} onClick={() => setGender(g)}>
              {t(g)}
            </button>
          ))}
        </div>
      </fieldset>

      <fieldset>
        <legend>{t('mustHave')}</legend>
        <div className="chips">
          {shown.map((f) => (
            <button key={f} className={'chip' + (filters.includes(f) ? ' on' : '')} aria-pressed={filters.includes(f)} onClick={() => toggle(f)}>
              {t(('f_' + f) as Key)}
            </button>
          ))}
        </div>
      </fieldset>

      <fieldset>
        <legend>{t('maxBudget')}</legend>
        <div className="chips">
          <button className={'chip' + (maxPrice === null ? ' on' : '')} onClick={() => setMaxPrice(null)}>{t('any')}</button>
          {BUDGETS.map((b) => (
            <button key={b} className={'chip' + (maxPrice === b ? ' on' : '')} onClick={() => setMaxPrice(b)}>
              ≤ ₹{b.toLocaleString('en-IN')}
            </button>
          ))}
        </div>
      </fieldset>

      <button className="primary" onClick={go}>{t('show')}</button>

      <div className="trust">
        <Shield />
        <p>{t('trust')}</p>
      </div>
    </div>
  )
}

export function Shield() {
  return (
    <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="#F2B27E" strokeWidth="2" aria-hidden="true">
      <path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6l8-3z" />
      <path d="M8.5 12l2.5 2.5 4.5-5" />
    </svg>
  )
}
