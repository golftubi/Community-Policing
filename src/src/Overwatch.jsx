import { useEffect, useState } from 'react'
import { MapContainer, TileLayer, CircleMarker, Popup } from 'react-leaflet'
import { supabase } from './supabaseClient'
import 'leaflet/dist/leaflet.css'

const LAGOS_CENTER = [6.5244, 3.3792]
const LAGOS_TIME_ZONE = 'Africa/Lagos'

function getLagosDayWindow(now = new Date()) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: LAGOS_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(now)
  const values = Object.fromEntries(parts.map(({ type, value }) => [type, value]))
  const day = `${values.year}-${values.month}-${values.day}`
  const [year, month, date] = day.split('-').map(Number)
  const nextDay = new Date(Date.UTC(year, month - 1, date + 1)).toISOString().slice(0, 10)
  return {
    day,
    start: `${day}T00:00:00+01:00`,
    end: `${nextDay}T00:00:00+01:00`,
  }
}

function StatCard({ icon, iconBg, label, value, caption }) {
  return (
    <div className="stat-card">
      <div className="stat-card-top">
        <span className="stat-card-label">{label}</span>
        <span className="stat-card-icon" style={{ background: iconBg }}>{icon}</span>
      </div>
      <div className="stat-card-value">{value}</div>
      <div className="stat-card-caption">{caption}</div>
    </div>
  )
}

function DeptBar({ label, value, max }) {
  const pct = max > 0 ? Math.round((value / max) * 100) : 0
  return (
    <div className="dept-bar-row">
      <div className="dept-bar-head">
        <span>{label}</span>
        <span className="mono">{value}</span>
      </div>
      <div className="dept-bar-track">
        <div className="dept-bar-fill" style={{ width: `${pct}%` }} />
      </div>
    </div>
  )
}

export default function Overwatch({ onNavigate }) {
  const [stats, setStats] = useState({ active: 0, critical: 0, cases: 0, officers: 0, totalIncidents: 0, dailyIncidents: 0, dailyCritical: 0 })
  const [recent, setRecent] = useState([])
  const [byDept, setByDept] = useState({ Admin: 0, Operations: 0, Intelligence: 0, Provost: 0, Parade: 0 })
  const [heatPoints, setHeatPoints] = useState([])
  const [scope, setScope] = useState(null)
  const [lagosDay, setLagosDay] = useState(() => getLagosDayWindow())

  useEffect(() => {
    supabase.auth.getUser().then(async ({ data }) => {
      if (!data.user) return
      const { data: profile } = await supabase.from('profiles')
        .select('role, authority_level, org_level, division_name, command_name, access_scope, department')
        .eq('id', data.user.id).single()
      setScope(profile)
    })
  }, [])

  const heading = (() => {
    if (!scope) return 'Operations Dashboard'
    if (scope.role === 'admin' || scope.authority_level === 'super_admin') return 'Super Admin — Platform Control'
    if (scope.authority_level === 'state_overwatch') return 'State Overwatch'
    if (scope.authority_level === 'state_department') return `State Department — ${scope.department || 'Department'}`
    if (scope.authority_level === 'divisional_overwatch') return `${scope.division_name || 'Division'} Overwatch`
    if (scope.authority_level === 'divisional_department') return `${scope.division_name || 'Division'} — ${scope.department || 'Department'} Department`
    if (scope.authority_level === 'command_overwatch') return `${scope.command_name || 'Command'} Overwatch`
    if (scope.authority_level === 'command_department') return `${scope.command_name || 'Command'} — ${scope.department || 'Department'} Department`
    if (scope.authority_level === 'field_officer') return `${scope.command_name || 'Command'} — Field Officer`
    return 'Operations Dashboard'
  })()

  const tierLabel = (() => {
    if (!scope) return ''
    if (scope.role === 'admin' || scope.authority_level === 'super_admin') return 'Platform-owner controls — separate from the six operational Overwatch authority tiers.'
    if (scope.access_scope === 'full') return 'Full access — all departments within this unit.'
    if (scope.access_scope === 'department') return `${scope.department || 'Department'} only, within this unit.`
    return ''
  })()

  useEffect(() => {
    let active = true
    let midnightTimer

    async function load() {
      const window = getLagosDayWindow()
      if (active) setLagosDay(window)
      const [activeRes, criticalRes, casesRes, officersRes, totalIncRes, dailyIncRes, dailyCriticalRes, recentRes, incByDeptRes, heatRes] = await Promise.all([
        supabase.from('incident').select('id', { count: 'exact', head: true }).in('status', ['Reported', 'Under Investigation', 'Dispatched']),
        supabase.from('incident').select('id', { count: 'exact', head: true }).eq('priority', 'Critical'),
        supabase.from('case').select('id', { count: 'exact', head: true }).in('status', ['Open', 'Active']),
        supabase.from('officer').select('id', { count: 'exact', head: true }).eq('status', 'Active'),
        supabase.from('incident').select('id', { count: 'exact', head: true }),
        supabase.from('incident').select('id', { count: 'exact', head: true }).gte('created_at', window.start).lt('created_at', window.end),
        supabase.from('incident').select('id', { count: 'exact', head: true }).eq('priority', 'Critical').gte('created_at', window.start).lt('created_at', window.end),
        supabase.from('incident').select('id, title, type, priority, status, created_at').gte('created_at', window.start).lt('created_at', window.end).order('created_at', { ascending: false }).limit(5),
        supabase.from('incident').select('department'),
        supabase.from('incident').select('latitude, longitude, title, priority').not('latitude', 'is', null).limit(200),
      ])
      if (!active) return
      setStats({
        active: activeRes.count || 0,
        critical: criticalRes.count || 0,
        cases: casesRes.count || 0,
        officers: officersRes.count || 0,
        totalIncidents: totalIncRes.count || 0,
        dailyIncidents: dailyIncRes.count || 0,
        dailyCritical: dailyCriticalRes.count || 0,
      })
      setRecent(recentRes.data || [])
      const counts = { Admin: 0, Operations: 0, Intelligence: 0, Provost: 0, Parade: 0 }
      ;(incByDeptRes.data || []).forEach((r) => { if (counts[r.department] !== undefined) counts[r.department] += 1 })
      setByDept(counts)
      setHeatPoints(heatRes.data || [])

      const untilMidnight = new Date(window.end).getTime() - Date.now() + 1000
      midnightTimer = setTimeout(load, Math.max(1000, untilMidnight))
    }

    load()
    return () => {
      active = false
      if (midnightTimer) clearTimeout(midnightTimer)
    }
  }, [])

  const maxDept = Math.max(1, ...Object.values(byDept))
  const dayLabel = new Date(lagosDay.start).toLocaleDateString('en-GB', {
    timeZone: LAGOS_TIME_ZONE, day: '2-digit', month: 'short', year: 'numeric',
  })

  return (
    <div className="ow-screen">
      <div className="ow-eyebrow">⚡ COMMAND OVERVIEW</div>
      <h1 className="ow-title">{heading}</h1>
      <p className="ow-sub">{tierLabel}</p>

      <div className="stat-grid">
        <StatCard icon="📄" iconBg="rgba(79,124,214,0.15)" label="ACTIVE INCIDENTS" value={stats.active} caption="All unresolved incidents" />
        <StatCard icon="⚠" iconBg="rgba(193,72,60,0.15)" label="CRITICAL PRIORITY" value={stats.critical} caption="Requires immediate action" />
        <StatCard icon="🔒" iconBg="rgba(76,148,132,0.15)" label="ACTIVE CASES" value={stats.cases} caption="All open cases" />
        <StatCard icon="👥" iconBg="rgba(140,110,214,0.15)" label="OFFICERS ACTIVE" value={stats.officers} caption="On roster" />
      </div>

      <div className="ow-card">
        <div className="ow-card-head">
          <h3>Recent Incidents — Today (Lagos)</h3>
          <button className="ow-link" onClick={() => onNavigate?.('incidents')}>View all</button>
        </div>
        {recent.length === 0 ? (
          <p className="empty-row">No incidents reported today in Lagos.</p>
        ) : (
          <div className="ow-recent-list">
            {recent.map((r) => (
              <div key={r.id} className="ow-recent-item">
                <span className="queue-priority" style={{ background: r.priority === 'Critical' ? 'var(--red)' : r.priority === 'High' ? '#D9772F' : 'var(--amber)' }} />
                <span className="ow-recent-title">{r.title}</span>
                <span className="topbar-sub">{r.type}</span>
                <span className="badge badge-active">{r.status}</span>
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="ow-card">
        <h3>By Department</h3>
        <DeptBar label="Admin" value={byDept.Admin} max={maxDept} />
        <DeptBar label="Operations" value={byDept.Operations} max={maxDept} />
        <DeptBar label="Intelligence" value={byDept.Intelligence} max={maxDept} />
        <DeptBar label="Provost" value={byDept.Provost} max={maxDept} />
        <DeptBar label="Parade" value={byDept.Parade} max={maxDept} />
      </div>

      <div className="ow-card">
        <h3>Crime Heat Map</h3>
        <div className="ow-map">
          <MapContainer center={LAGOS_CENTER} zoom={10} style={{ height: '100%', width: '100%' }}>
            <TileLayer attribution="&copy; OpenStreetMap contributors" url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
            {heatPoints.map((p, i) => (
              <CircleMarker key={i} center={[p.latitude, p.longitude]} radius={6} pathOptions={{ color: '#E2A33E', fillOpacity: 0.6 }}>
                <Popup>{p.title} · {p.priority}</Popup>
              </CircleMarker>
            ))}
          </MapContainer>
        </div>
      </div>

      <div className="ow-sitrep">
        <div className="ow-sitrep-head">📋 DAILY SITREP</div>
        <p className="ow-sitrep-date">Lagos calendar day: {dayLabel} (WAT, UTC+1)</p>
        <div className="ow-sitrep-row"><span>Incidents reported today</span><span className="mono">{stats.dailyIncidents}</span></div>
        <div className="ow-sitrep-row"><span>Critical incidents reported today</span><span className="mono">{stats.dailyCritical}</span></div>
        <div className="ow-sitrep-row"><span>Active incidents (all unresolved)</span><span className="mono">{stats.active}</span></div>
        <div className="ow-sitrep-row"><span>Active cases (all open)</span><span className="mono">{stats.cases}</span></div>
      </div>

      <div className="ow-quick-action">
        <div className="ow-quick-label">QUICK ACTION</div>
        <p>Log a new incident into the system for immediate departmental routing.</p>
        <button className="ow-quick-btn" onClick={() => onNavigate?.('incidents')}>+ Report Incident</button>
      </div>
    </div>
  )
}
