import { useState, type FormEvent } from 'react'
import { applyAsOwner } from '../api'
import { useT } from '../i18n'
import { AREAS } from '../places'

export default function Owners() {
  const { t, lang } = useT()
  const [state, setState] = useState<'idle' | 'sending' | 'done' | 'error'>('idle')

  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const f = new FormData(e.currentTarget)
    setState('sending')
    try {
      await applyAsOwner({
        ownerName: String(f.get('owner')), phone: String(f.get('phone')), hostelName: String(f.get('hostel')),
        area: String(f.get('area')), gender: f.get('gender') === 'boys' ? 'boys' : 'girls',
        beds: Number(f.get('beds')) || 0, notes: String(f.get('notes') ?? ''),
      })
      setState('done')
    } catch { setState('error') }
  }

  if (state === 'done') return <div className="stack"><h1>{t('ownerTitle')}</h1><p className="panel">{t('ownerSent')}</p></div>

  return (
    <form className="stack" onSubmit={submit}>
      <h1>{t('ownerTitle')}</h1>
      <p className="muted">{t('ownerSub')}</p>
      <label>{t('ownerName')}<input name="owner" required autoComplete="name" /></label>
      <label>{t('phone')}<input name="phone" required type="tel" inputMode="numeric" pattern="[6-9][0-9]{9}" maxLength={10} /></label>
      <label>{t('hostelName')}<input name="hostel" required /></label>
      <label>{t('area')}
        <select name="area">{AREAS.map((a) => <option key={a.id} value={a.name}>{lang === 'hi' ? a.nameHi : a.name}</option>)}<option value="Other">Other</option></select>
      </label>
      <fieldset>
        <legend>{t('hostelFor')}</legend>
        <div className="seg">
          <label className="radio"><input type="radio" name="gender" value="girls" defaultChecked />{t('girls')}</label>
          <label className="radio"><input type="radio" name="gender" value="boys" />{t('boys')}</label>
        </div>
      </fieldset>
      <label>{t('beds')}<input name="beds" type="number" min={1} max={1000} inputMode="numeric" /></label>
      <label>{t('notes')}<textarea name="notes" rows={3} /></label>
      {state === 'error' && <p className="error">{t('error')}</p>}
      <button className="primary" disabled={state === 'sending'}>{t('send')}</button>
    </form>
  )
}
