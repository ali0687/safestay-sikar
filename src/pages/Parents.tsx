import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { getSaved, listHostels } from '../api'
import { useT } from '../i18n'
import { rupees, safetyItems, safetyScore } from '../safety'
import type { Hostel } from '../types'

const CHECKLIST = {
  en: [
    'Meet the warden. For girls, check that she is a woman and lives on site.',
    'Ask to see the CCTV screen working, not just the cameras.',
    'Check the gate register or biometric log. Ask what happens after the in-time.',
    'Walk the route to the coaching yourself, in the evening if you can.',
    'Look for lights on the street and other girls or families living nearby.',
    'See the room, toilet, drinking water and the kitchen.',
    'Ask for the written fee receipt and refund rules before paying.',
    'Save the warden’s and the owner’s phone numbers.',
  ],
  hi: [
    'वार्डन से मिलें। लड़कियों के हॉस्टल में देखें कि वार्डन महिला हैं और वहीं रहती हैं।',
    'CCTV की स्क्रीन चालू देखें, सिर्फ़ कैमरे नहीं।',
    'गेट रजिस्टर या बायोमेट्रिक रिकॉर्ड देखें। पूछें कि तय समय के बाद क्या होता है।',
    'कोचिंग तक का रास्ता खुद चलकर देखें, हो सके तो शाम को।',
    'सड़क पर रोशनी और आसपास परिवारों का रहना देखें।',
    'कमरा, शौचालय, पीने का पानी और रसोई देखें।',
    'पैसे देने से पहले लिखित रसीद और रिफ़ंड नियम लें।',
    'वार्डन और मालिक का फ़ोन नंबर सेव करें।',
  ],
}

export default function Parents() {
  const { t, lang } = useT()
  const [saved, setSaved] = useState<Hostel[]>([])

  useEffect(() => {
    const ids = getSaved()
    listHostels().then((all) => setSaved(all.filter((h) => ids.includes(h.id))))
  }, [])

  return (
    <div className="stack">
      <h1>{t('parentsTitle')}</h1>

      <section className="panel">
        <div className="panel-head"><span>{t('savedCompare')}</span></div>
        {saved.length === 0 ? (
          <p className="muted">{t('noSaved')}</p>
        ) : (
          <div className="table-wrap">
            <table className="compare">
              <thead>
                <tr><th scope="col"></th>{saved.map((h) => <th key={h.id} scope="col"><Link to={`/hostel/${h.id}`}>{h.name}</Link></th>)}</tr>
              </thead>
              <tbody>
                <tr><th scope="row">{t('safety')}</th>{saved.map((h) => <td key={h.id}><b>{safetyScore(h).toFixed(1)}</b></td>)}</tr>
                <tr><th scope="row">₹{t('perMonth')}</th>{saved.map((h) => <td key={h.id}>{rupees(h.pricePerMonth)}</td>)}</tr>
                {safetyItems(saved[0]).map((row, i) => (
                  <tr key={row.key}>
                    <th scope="row">{row.key === 'verified' ? t('verified') : row.key === 'intime' ? 'In-time' : row.label}</th>
                    {saved.map((h) => { const it = safetyItems(h)[i]; return <td key={h.id} className={it.ok ? 'ok' : 'no'}>{it.ok ? '✓' : '✕'}</td> })}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <section className="panel">
        <div className="panel-head"><span>{t('visitChecklist')}</span></div>
        <ol className="list">{CHECKLIST[lang].map((c) => <li key={c}>{c}</li>)}</ol>
      </section>
    </div>
  )
}
