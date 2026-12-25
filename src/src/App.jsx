import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'
import Overwatch from './Overwatch'
import Incidents from './Incidents'
import CaseFiles from './CaseFiles'
import Admin from './Admin'
import Dispatch from './Dispatch'
import Divisions from './Divisions'
import Commands from './Commands'
import Officers from './Officers'
import OccurrenceBook from './OccurrenceBook'
import Intelligence from './Intelligence'
import Surveillance from './Surveillance'
import CrimeAnalysis from './CrimeAnalysis'
import Reports from './Reports'
import Notifications from './Notifications'
import { releaseThisDevice } from './push'

function LoginScreen() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  async function handleSubmit(e) {
    e.preventDefault()
    setError('')
    setSubmitting(true)
    const { error } = await supabase.auth.signInWithPassword({ email, password })
    if (error) setError(error.message)
    setSubmitting(false)
  }

  return (
    <div className="auth-screen">
      <div className="auth-panel">
        <div className="auth-mark">
          <span className="auth-mark-name">Community Policing</span>
        </div>
        <p className="auth-sub">Sign in with your officer credentials to reach the operations console.</p>
        <form onSubmit={handleSubmit} className="auth-form">
          <label>
            Email
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              autoComplete="username"
              required
            />
          </label>
          <label>
            Password
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              autoComplete="current-password"
              required
            />
          </label>
          {error ? <p className="auth-error">{error}</p> : null}
          <button type="submit" disabled={submitting}>
            {submitting ? 'Signing in…' : 'Sign in'}
          </button>
        </form>
      </div>
    </div>
  )
}

const VIEW_TITLES = {
  dispatch: { title: 'Operations', sub: 'Live incident queue and unit dispatch.' },
  divisions: { title: 'Divisions', sub: 'Organisational structure, drill into commands per division.' },
  commands: { title: 'Commands', sub: 'All commands across the state, searchable by division.' },
  officers: { title: 'Officers', sub: 'Roster filtered by your access — department, division, rank.' },
  ob: { title: 'Occurrence Book', sub: 'Append-only, hash-chained station ledger.' },
  crimeanalysis: { title: 'Crime Analysis', sub: 'Incident trends by type, LGA and priority.' },
  reports: { title: 'Reports', sub: 'Daily, weekly and monthly summaries.' },
}

const PAGES_WITH_OWN_HEADER = new Set(['overwatch', 'incidents', 'casefiles', 'admin', 'intelligence', 'surveillance', 'crimeanalysis', 'reports'])
const KNOWN_VIEWS = new Set(['overwatch', 'incidents', 'dispatch', 'casefiles', 'intelligence', 'surveillance', 'crimeanalysis', 'reports', 'divisions', 'commands', 'officers', 'ob', 'admin'])
const OFFICER_VIEWS = new Set(['incidents', 'casefiles'])

function Dashboard({ session }) {
  // A tapped push notification can launch the app straight to a screen: /?view=incidents
  const [view, setView] = useState(() => {
    const requested = new URLSearchParams(window.location.search).get('view')
    return KNOWN_VIEWS.has(requested) ? requested : 'overwatch'
  })
  const [scope, setScope] = useState(null)

  useEffect(() => {
    if (window.location.search) window.history.replaceState({}, '', window.location.pathname)
  }, [])

  useEffect(() => {
    supabase.from('profiles').select('role, access_scope').eq('id', session.user.id).single()
      .then(({ data }) => {
        setScope(data)
        // Officer tier has no dashboard access - land them on Incidents instead.
        if (data?.role !== 'admin' && data?.access_scope === 'officer') setView('incidents')
      })
  }, [session.user.id])

  const isOfficer = scope && scope.role !== 'admin' && scope.access_scope === 'officer'

  // Tapping an alert (in the bell or an OS notification) opens the right screen.
  function openFromAlert(link) {
    if (!KNOWN_VIEWS.has(link)) return
    if (isOfficer && !OFFICER_VIEWS.has(link)) return
    setView(link)
  }

  useEffect(() => {
    if (!('serviceWorker' in navigator)) return undefined
    const onMessage = (event) => {
      if (event.data && event.data.type === 'navigate') openFromAlert(event.data.link)
    }
    navigator.serviceWorker.addEventListener('message', onMessage)
    return () => navigator.serviceWorker.removeEventListener('message', onMessage)
  })

  return (
    <div className="shell">
      <Notifications userId={session.user.id} onNavigate={openFromAlert} />
      <aside className="rail">
        <div className="rail-mark">
          <span className="rail-mark-name">Community Policing</span>
        </div>
        <nav className="rail-nav">
          {!isOfficer && (
            <span className={`rail-item ${view === 'overwatch' ? 'active' : ''}`} onClick={() => setView('overwatch')}>Overwatch</span>
          )}
          <span className={`rail-item ${view === 'incidents' ? 'active' : ''}`} onClick={() => setView('incidents')}>Incidents</span>
          {!isOfficer && (
            <span className={`rail-item ${view === 'dispatch' ? 'active' : ''}`} onClick={() => setView('dispatch')}>Operations</span>
          )}
          <span className={`rail-item ${view === 'casefiles' ? 'active' : ''}`} onClick={() => setView('casefiles')}>Case Files</span>
          {!isOfficer && (
            <>
              <span className={`rail-item ${view === 'intelligence' ? 'active' : ''}`} onClick={() => setView('intelligence')}>Intelligence</span>
              <span className={`rail-item ${view === 'surveillance' ? 'active' : ''}`} onClick={() => setView('surveillance')}>Surveillance</span>
              <span className={`rail-item ${view === 'crimeanalysis' ? 'active' : ''}`} onClick={() => setView('crimeanalysis')}>Crime Analysis</span>
              <span className={`rail-item ${view === 'reports' ? 'active' : ''}`} onClick={() => setView('reports')}>Reports</span>
              <span className={`rail-item ${view === 'divisions' ? 'active' : ''}`} onClick={() => setView('divisions')}>Divisions</span>
              <span className={`rail-item ${view === 'commands' ? 'active' : ''}`} onClick={() => setView('commands')}>Commands</span>
              <span className={`rail-item ${view === 'officers' ? 'active' : ''}`} onClick={() => setView('officers')}>Officers</span>
              <span className={`rail-item ${view === 'ob' ? 'active' : ''}`} onClick={() => setView('ob')}>Occurrence Book</span>
              <span className={`rail-item ${view === 'admin' ? 'active' : ''}`} onClick={() => setView('admin')}>Admin</span>
            </>
          )}
        </nav>
        <button className="rail-signout" onClick={async () => { await releaseThisDevice(); supabase.auth.signOut() }}>
          Sign out
        </button>
      </aside>

      <main className="main main-full">
        {!PAGES_WITH_OWN_HEADER.has(view) && (
          <header className="topbar">
            <div>
              <h1>{VIEW_TITLES[view]?.title}</h1>
              <p className="topbar-sub">{VIEW_TITLES[view]?.sub}</p>
            </div>
            <span className="session-email">{session.user.email}</span>
          </header>
        )}

        {view === 'overwatch' && <Overwatch onNavigate={setView} />}
        {view === 'incidents' && <Incidents />}
        {view === 'dispatch' && <Dispatch />}
        {view === 'casefiles' && <CaseFiles />}
        {view === 'divisions' && <Divisions />}
        {view === 'commands' && <Commands />}
        {view === 'officers' && <Officers />}
        {view === 'ob' && <OccurrenceBook />}
        {view === 'intelligence' && <Intelligence />}
        {view === 'surveillance' && <Surveillance />}
        {view === 'crimeanalysis' && <CrimeAnalysis />}
        {view === 'reports' && <Reports />}
        {view === 'admin' && <Admin />}
      </main>
    </div>
  )
}

export default function App() {
  const [session, setSession] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session)
      setLoading(false)
    })
    const { data: listener } = supabase.auth.onAuthStateChange((_event, newSession) => {
      setSession(newSession)
    })
    return () => listener.subscription.unsubscribe()
  }, [])

  if (loading) return <div className="boot">Loading console…</div>
  return session ? <Dashboard session={session} /> : <LoginScreen />
}
