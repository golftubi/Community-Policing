import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'
import Overwatch from './Overwatch'
import Incidents from './Incidents'
import CitizenReports from './CitizenReports'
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
  ob: { title: 'Occurrence Book', sub: 'Append-only, hash-chained Command ledger.' },
  crimeanalysis: { title: 'Crime Analysis', sub: 'Incident trends by type, LGA and priority.' },
  reports: { title: 'Reports', sub: 'Daily, weekly and monthly summaries.' },
}

const PAGES_WITH_OWN_HEADER = new Set(['overwatch', 'incidents', 'casefiles', 'admin', 'intelligence', 'surveillance', 'crimeanalysis', 'reports', 'citizenreports'])
const KNOWN_VIEWS = new Set(['overwatch', 'incidents', 'dispatch', 'casefiles', 'intelligence', 'surveillance', 'crimeanalysis', 'reports', 'divisions', 'commands', 'officers', 'ob', 'admin', 'citizenreports'])
const OFFICER_VIEWS = new Set(['incidents', 'casefiles'])

function Dashboard({ session }) {
  // A tapped push notification can launch the app straight to a screen: /?view=incidents
  const [view, setView] = useState(() => {
    const requested = new URLSearchParams(window.location.search).get('view')
    return KNOWN_VIEWS.has(requested) ? requested : 'overwatch'
  })
  const [scope, setScope] = useState(null)
  const [scopeLoading, setScopeLoading] = useState(true)
  const [scopeError, setScopeError] = useState('')

  useEffect(() => {
    if (window.location.search) window.history.replaceState({}, '', window.location.pathname)
  }, [])

  useEffect(() => {
    let active = true
    supabase.from('profiles').select('role, access_scope, department, org_level, division_id, command_id, police_role, read_only, authority_level').eq('id', session.user.id).single()
      .then(({ data, error }) => {
        if (!active) return
        if (error || !data) {
          setScopeError(error?.message || 'No access profile was found for this account.')
          setScopeLoading(false)
          return
        }
        setScope(data)
        setScopeLoading(false)
      })
    return () => { active = false }
  }, [session.user.id])

  const isAdmin = scope?.role === 'admin'
  const canReviewCitizen = isAdmin || scope?.authority_level === 'state_overwatch'
  const isOfficer = Boolean(scope && !isAdmin && scope.access_scope === 'officer')
  const requestedView = view === 'admin' && !isAdmin ? (isOfficer ? 'incidents' : 'overwatch') : view === 'citizenreports' && !canReviewCitizen ? 'overwatch' : view
  const effectiveView = isOfficer && !OFFICER_VIEWS.has(requestedView) ? 'incidents' : requestedView

  // Tapping an alert (in the bell or an OS notification) opens the right screen.
  function openFromAlert(link) {
    if (!KNOWN_VIEWS.has(link)) return
    if (link === 'citizenreports' && !canReviewCitizen) return
    if (isOfficer && !OFFICER_VIEWS.has(link)) return
    setView(link)
  }

  // Register this hook before any conditional return so hook order stays stable.
  useEffect(() => {
    if (!('serviceWorker' in navigator)) return undefined
    const onMessage = (event) => {
      if (event.data && event.data.type === 'navigate') openFromAlert(event.data.link)
    }
    navigator.serviceWorker.addEventListener('message', onMessage)
    return () => navigator.serviceWorker.removeEventListener('message', onMessage)
  })

  // Fail closed until the signed-in user's database access scope is verified.
  if (scopeLoading) return <div className="boot">Verifying account permissions…</div>
  if (scopeError || !scope) {
    return (
      <div className="auth-screen">
        <div className="auth-panel">
          <h2>Access could not be verified</h2>
          <p className="auth-sub">Your account permissions could not be loaded. Please sign in again or contact the system administrator.</p>
          <button onClick={() => supabase.auth.signOut()}>Sign out</button>
        </div>
      </div>
    )
  }

  return (
    <div className="shell">
      <Notifications userId={session.user.id} onNavigate={openFromAlert} />
      <aside className="rail">
        <div className="rail-mark">
          <span className="rail-mark-name">Community Policing</span>
        </div>
        <nav className="rail-nav">
          {!isOfficer && (
            <span className={`rail-item ${effectiveView === 'overwatch' ? 'active' : ''}`} onClick={() => setView('overwatch')}>Overwatch</span>
          )}
          <span className={`rail-item ${effectiveView === 'incidents' ? 'active' : ''}`} onClick={() => setView('incidents')}>Incidents</span>
          {canReviewCitizen && <span className={`rail-item ${effectiveView === 'citizenreports' ? 'active' : ''}`} onClick={() => setView('citizenreports')}>Citizen Reports</span>}
          {!isOfficer && (
            <span className={`rail-item ${effectiveView === 'dispatch' ? 'active' : ''}`} onClick={() => setView('dispatch')}>Operations</span>
          )}
          <span className={`rail-item ${effectiveView === 'casefiles' ? 'active' : ''}`} onClick={() => setView('casefiles')}>Case Files</span>
          {!isOfficer && (
            <>
              <span className={`rail-item ${effectiveView === 'intelligence' ? 'active' : ''}`} onClick={() => setView('intelligence')}>Intelligence</span>
              <span className={`rail-item ${effectiveView === 'surveillance' ? 'active' : ''}`} onClick={() => setView('surveillance')}>Surveillance</span>
              <span className={`rail-item ${effectiveView === 'crimeanalysis' ? 'active' : ''}`} onClick={() => setView('crimeanalysis')}>Crime Analysis</span>
              <span className={`rail-item ${effectiveView === 'reports' ? 'active' : ''}`} onClick={() => setView('reports')}>Reports</span>
              <span className={`rail-item ${effectiveView === 'divisions' ? 'active' : ''}`} onClick={() => setView('divisions')}>Divisions</span>
              <span className={`rail-item ${effectiveView === 'commands' ? 'active' : ''}`} onClick={() => setView('commands')}>Commands</span>
              <span className={`rail-item ${effectiveView === 'officers' ? 'active' : ''}`} onClick={() => setView('officers')}>Officers</span>
              <span className={`rail-item ${effectiveView === 'ob' ? 'active' : ''}`} onClick={() => setView('ob')}>Occurrence Book</span>
              {isAdmin && <span className={`rail-item ${effectiveView === 'admin' ? 'active' : ''}`} onClick={() => setView('admin')}>Admin</span>}
            </>
          )}
        </nav>
        <button className="rail-signout" onClick={async () => { await releaseThisDevice(); supabase.auth.signOut() }}>
          Sign out
        </button>
      </aside>

      <main className="main main-full">
        {!PAGES_WITH_OWN_HEADER.has(effectiveView) && (
          <header className="topbar">
            <div>
              <h1>{VIEW_TITLES[effectiveView]?.title}</h1>
              <p className="topbar-sub">{VIEW_TITLES[effectiveView]?.sub}</p>
            </div>
            <span className="session-email">{session.user.email}</span>
          </header>
        )}

        {effectiveView === 'overwatch' && <Overwatch onNavigate={setView} />}
        {effectiveView === 'incidents' && <Incidents scope={scope} />}
        {effectiveView === 'citizenreports' && canReviewCitizen && <CitizenReports />}
        {effectiveView === 'dispatch' && <Dispatch scope={scope} />}
        {effectiveView === 'casefiles' && <CaseFiles scope={scope} />}
        {effectiveView === 'divisions' && <Divisions />}
        {effectiveView === 'commands' && <Commands />}
        {effectiveView === 'officers' && <Officers />}
        {effectiveView === 'ob' && <OccurrenceBook />}
        {effectiveView === 'intelligence' && <Intelligence scope={scope} />}
        {effectiveView === 'surveillance' && <Surveillance scope={scope} />}
        {effectiveView === 'crimeanalysis' && <CrimeAnalysis />}
        {effectiveView === 'reports' && <Reports />}
        {effectiveView === 'admin' && isAdmin && <Admin />}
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
