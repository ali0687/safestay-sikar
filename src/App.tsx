import { NavLink, Route, Routes } from 'react-router-dom'
import { useT } from './i18n'
import Home from './pages/Home'
import List from './pages/List'
import Detail from './pages/Detail'
import Parents from './pages/Parents'
import Owners from './pages/Owners'

export default function App() {
  const { t, lang, setLang } = useT()
  return (
    <div className="app" lang={lang}>
      <header className="top">
        <NavLink to="/" className="brand">{t('appName')}</NavLink>
        <button className="lang" onClick={() => setLang(lang === 'en' ? 'hi' : 'en')}>
          {lang === 'en' ? 'हिंदी' : 'English'}
        </button>
      </header>
      <main className="content">
        <Routes>
          <Route path="/" element={<Home />} />
          <Route path="/hostels" element={<List />} />
          <Route path="/hostel/:id" element={<Detail />} />
          <Route path="/parents" element={<Parents />} />
          <Route path="/owners" element={<Owners />} />
        </Routes>
      </main>
      <nav className="tabs">
        <NavLink to="/" end>{t('tabSearch')}</NavLink>
        <NavLink to="/parents">{t('tabParents')}</NavLink>
        <NavLink to="/owners">{t('tabOwners')}</NavLink>
      </nav>
    </div>
  )
}
