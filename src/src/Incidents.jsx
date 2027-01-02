import { useEffect, useMemo, useState } from 'react'
import { MapContainer, TileLayer, Marker, Popup } from 'react-leaflet'
import { supabase } from './supabaseClient'
import { useGps } from './useGps'
import 'leaflet/dist/leaflet.css'
import L from 'leaflet'

delete L.Icon.Default.prototype._getIconUrl
L.Icon.Default.mergeOptions({
  iconRetinaUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-icon-2x.png',
  iconUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-icon.png',
  shadowUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-shadow.png',
})

const LAGOS_CENTER = [6.5244, 3.3792]

const INCIDENT_TYPES = [
  'Robbery', 'Assault', 'Burglary', 'Homicide', 'Traffic Accident', 'Kidnapping', 'Cybercrime',
  'Public Disturbance', 'Drug Offense', 'Firearm Incident', 'Missing Person', 'Other',
]
const PRIORITIES = ['Low', 'Medium', 'High', 'Critical']
const STATUSES = ['Reported', 'Under Investigation', 'Dispatched', 'Resolved', 'Closed']
const DEPARTMENTS = ['Admin', 'Intelligence', 'Operations', 'Provost', 'Parade']

function nowLocalDatetime() {
  const d = new Date()
  d.setMinutes(d.getMinutes() - d.getTimezoneOffset())
  return d.toISOString().slice(0, 16)
}

function GpsBanner({ gps }) {
  const { status, coords, request } = gps
  if (status === 'locating' && !coords) {
    return (
      <div className="gps-banner gps-banner-warn">
        <span className="gps-pulse">📡</span>
        <div className="gps-banner-body">
          <div className="gps-banner-title">Getting your GPS location…</div>
          <div className="gps-banner-sub">Allow location access if your browser asks.</div>
        </div>
      </div>
    )
  }
  if (coords) {
    const good = coords.accuracy <= 100
    return (
      <div className={`gps-banner ${good ? 'gps-banner-ok' : 'gps-banner-warn'}`}>
        <span>📍</span>
        <div className="gps-banner-body">
          <div className="gps-banner-title">
            {status === 'locating' ? 'Refining GPS fix…' : 'GPS location locked'} · ±{Math.round(coords.accuracy)} m
          </div>
          <div className="gps-banner-sub">
            {coords.latitude.toFixed(5)}, {coords.longitude.toFixed(5)}
            {good ? '' : ' · low accuracy — move to open sky and refresh for a better fix'}
          </div>
        </div>
        <button type="button" onClick={request}>Refresh</button>
      </div>
    )
  }
  const reason = {
    denied: 'Location permission was denied. Allow it for this site in your browser settings, then retry.',
    unavailable: 'This device or browser has no GPS support.',
    timeout: 'No GPS fix was obtained in time.',
    error: 'GPS could not be read.',
    idle: 'GPS has not been requested yet.',
  }[status] || 'GPS is unavailable.'
  return (
    <div className="gps-banner gps-banner-bad">
      <span>⚠️</span>
      <div className="gps-banner-body">
        <div className="gps-banner-title">No GPS location</div>
        <div className="gps-banner-sub">{reason} Without GPS the alert is routed by the written address only.</div>
      </div>
      <button type="button" onClick={request}>Retry</button>
    </div>
  )
}

function RouteBadge({ incident }) {
  if (incident.routing_method === 'gps_reviewed' && incident.routing_confirmed) return <span className="badge route-ok">📍 GPS boundary reviewed</span>
  if (incident.routing_method === 'gps_manual_review' && incident.routing_confirmed) return <span className="badge route-ok">📍 GPS retained · manual Command confirmation</span>
  if (incident.routing_method === 'gps_polygon_candidate') return <span className="badge route-warn">📍 GPS polygon candidate · awaiting review</span>
  if (incident.routing_method === 'gps_pending_review') return <span className="badge route-warn">📍 GPS captured · no validated boundary match</span>
  if (incident.routing_method === 'gps_low_accuracy') return <span className="badge route-warn">📍 GPS accuracy too low · review required</span>
  if (incident.routing_method === 'address_candidate') return <span className="badge route-warn">🏷 Address suggestion only · not assigned</span>
  if (incident.routing_method === 'manual_review' && incident.routing_confirmed) return <span className="badge route-ok">Manual Command confirmation</span>
  if (incident.routing_method === 'none') return <span className="badge route-bad">Unrouted · State Overwatch review</span>
  return null
}

function ReportIncidentForm({ onCancel, onCreated, scope }) {
  const gps = useGps()
  const [form, setForm] = useState({
    title: '', type: 'Robbery', priority: 'Medium', department: scope?.access_scope === 'department' ? (scope.department || 'Operations') : 'Operations', description: '',
    location: '', lga: '', state: 'Lagos', incidentDate: nowLocalDatetime(),
    reporterName: '', reporterPhone: '', assignedOfficer: '', suspectInfo: '', victims: '',
    weaponInvolved: false, fatalities: 0, injuries: 0,
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  function set(field, value) {
    setForm((f) => ({ ...f, [field]: value }))
  }

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { data: userData } = await supabase.auth.getUser()
    const { error } = await supabase.from('incident').insert({
      title: form.title,
      type: form.type,
      priority: form.priority,
      department: form.department,
      description: form.description,
      location: form.location,
      lga: form.lga || null,
      state: form.state || 'Lagos',
      incident_date: new Date(form.incidentDate).toISOString(),
      reporter_name: form.reporterName || null,
      reporter_phone: form.reporterPhone || null,
      assigned_officer_name: form.assignedOfficer || null,
      suspect_info: form.suspectInfo || null,
      victims: form.victims || null,
      weapon_involved: form.weaponInvolved,
      fatalities: form.fatalities || 0,
      injuries: form.injuries || 0,
      status: 'Reported',
      source: 'Internal',
      created_by: userData?.user?.id || null,
      latitude: gps.coords ? gps.coords.latitude : null,
      longitude: gps.coords ? gps.coords.longitude : null,
      gps_accuracy_m: gps.coords ? Math.round(gps.coords.accuracy * 10) / 10 : null,
    })
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    onCreated()
  }

  return (
    <div className="report-screen">
      <h1 className="ow-title">Report an Incident</h1>
      <p className="ow-sub">File a new incident. GPS decides who is alerted first; the written address confirms it.</p>

      <form onSubmit={handleSubmit}>
        <div className="report-card">
          <h4 className="report-card-title">INCIDENT SUMMARY</h4>
          <label>
            Title *
            <input required placeholder="Brief title of the incident" value={form.title} onChange={(e) => set('title', e.target.value)} />
          </label>
          <label>
            Type
            <select value={form.type} onChange={(e) => set('type', e.target.value)}>
              {INCIDENT_TYPES.map((t) => <option key={t} value={t}>{t}</option>)}
            </select>
          </label>
          <label>
            Priority
            <select value={form.priority} onChange={(e) => set('priority', e.target.value)}>
              {PRIORITIES.map((p) => <option key={p} value={p}>{p}</option>)}
            </select>
          </label>
          {scope?.access_scope === 'full' ? (
            <label>
              Department
              <select value={form.department} onChange={(e) => set('department', e.target.value)}>
                {DEPARTMENTS.map((d) => <option key={d} value={d}>{d}</option>)}
              </select>
            </label>
          ) : (
            <p className="topbar-sub">Department: <strong>{scope?.access_scope === 'officer' ? 'Operations' : form.department}</strong></p>
          )}
          <label>
            Description *
            <textarea required rows={4} placeholder="Full narrative of what occurred…" value={form.description} onChange={(e) => set('description', e.target.value)} />
          </label>
        </div>

        <div className="report-card">
          <h4 className="report-card-title">LOCATION &amp; TIME</h4>
          <GpsBanner gps={gps} />
          <label>
            Written address / landmark *
            <input required placeholder="Street, junction, bus stop or landmark" value={form.location} onChange={(e) => set('location', e.target.value)} />
          </label>
          <label>
            LGA / LCDA
            <input placeholder="e.g. Ikeja, Surulere, Ajeromi-Ifelodun" value={form.lga} onChange={(e) => set('lga', e.target.value)} />
          </label>
          <label>
            State
            <input value={form.state} onChange={(e) => set('state', e.target.value)} />
          </label>
          <label>
            Date &amp; Time of Incident
            <input type="datetime-local" value={form.incidentDate} onChange={(e) => set('incidentDate', e.target.value)} />
          </label>
        </div>

        <div className="report-card">
          <h4 className="report-card-title">PARTIES INVOLVED</h4>
          <label>
            Reporter Name
            <input value={form.reporterName} onChange={(e) => set('reporterName', e.target.value)} />
          </label>
          <label>
            Reporter Phone
            <input value={form.reporterPhone} onChange={(e) => set('reporterPhone', e.target.value)} />
          </label>
          <label>
            Assigned Officer
            <input value={form.assignedOfficer} onChange={(e) => set('assignedOfficer', e.target.value)} />
          </label>
          <label>
            Suspect Info
            <input placeholder="Known suspect details" value={form.suspectInfo} onChange={(e) => set('suspectInfo', e.target.value)} />
          </label>
          <label>
            Victims
            <input placeholder="Victim information" value={form.victims} onChange={(e) => set('victims', e.target.value)} />
          </label>
          <label className="report-checkbox">
            <input type="checkbox" checked={form.weaponInvolved} onChange={(e) => set('weaponInvolved', e.target.checked)} />
            Weapon involved
          </label>
          <label>
            Fatalities
            <input type="number" min="0" value={form.fatalities} onChange={(e) => set('fatalities', Number(e.target.value))} />
          </label>
          <label>
            Injuries
            <input type="number" min="0" value={form.injuries} onChange={(e) => set('injuries', Number(e.target.value))} />
          </label>
        </div>

        {status.state === 'error' && <p className="load-error">{status.message}</p>}

        <div className="report-actions">
          <button type="button" className="report-cancel" onClick={onCancel}>Cancel</button>
          <button type="submit" className="report-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Filing…' : '💾 File Report'}
          </button>
        </div>
      </form>
    </div>
  )
}

export default function Incidents({ scope }) {
  const [incidents, setIncidents] = useState([])
  const [statusFilter, setStatusFilter] = useState('All Statuses')
  const [deptFilter, setDeptFilter] = useState('All Departments')
  const [search, setSearch] = useState('')
  const [showReport, setShowReport] = useState(false)
  const [loadError, setLoadError] = useState('')
  const [notice, setNotice] = useState('')

  async function load() {
    const { data, error } = await supabase
      .from('incident')
      .select('id, title, type, priority, status, department, location, lga, latitude, longitude, created_at, case_ref, gps_captured, routing_method, routing_confirmed, routing_note, address_command_id, gps_candidate_command_id, gps_candidate_division_id')
      .order('created_at', { ascending: false })
    if (error) {
      setLoadError(error.message)
      return
    }
    setIncidents(data || [])
  }

  useEffect(() => { load() }, [])

  const filtered = useMemo(() => {
    return incidents.filter((i) => {
      if (statusFilter !== 'All Statuses' && i.status !== statusFilter) return false
      if (deptFilter !== 'All Departments' && i.department !== deptFilter) return false
      if (search) {
        const q = search.toLowerCase()
        if (!i.title.toLowerCase().includes(q) && !(i.case_ref || '').toLowerCase().includes(q) && !(i.location || '').toLowerCase().includes(q)) return false
      }
      return true
    })
  }, [incidents, statusFilter, deptFilter, search])

  const mappable = filtered.filter((i) => i.latitude)

  if (showReport) {
    return (
      <ReportIncidentForm
            scope={scope}
        onCancel={() => setShowReport(false)}
        onCreated={() => {
          setShowReport(false)
          setNotice('Report saved. GPS and written-address evidence are retained; no Command is auto-assigned until a validated boundary or authorised reviewer confirms the destination.')
          load()
        }}
      />
    )
  }

  if (loadError) return <p className="load-error">Could not load incidents: {loadError}</p>

  return (
    <div className="inc-screen">
      <h1 className="ow-title">Incident Log</h1>
      <p className="ow-sub">{filtered.length} of {incidents.length} incidents shown.</p>

      {notice && <div className="notice-bar">{notice}</div>}

      <button className="ow-quick-btn inc-report-btn" onClick={() => { setNotice(''); setShowReport(true) }}>+ Report Incident</button>

      <input
        className="sheet-search"
        placeholder="Search by title, case ref, location…"
        value={search}
        onChange={(e) => setSearch(e.target.value)}
      />

      <div className="filter-bar">
        <select className="filter-select" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
          <option>All Statuses</option>
          {STATUSES.map((s) => <option key={s} value={s}>{s}</option>)}
        </select>
        <select className="filter-select" value={deptFilter} onChange={(e) => setDeptFilter(e.target.value)}>
          <option>All Departments</option>
          {DEPARTMENTS.map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
      </div>

      <div className="inc-map-label">INCIDENT MAP</div>
      <div className="inc-map">
        <MapContainer center={LAGOS_CENTER} zoom={11} style={{ height: '100%', width: '100%' }}>
          <TileLayer attribution="&copy; OpenStreetMap contributors" url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
          {mappable.map((i) => (
            <Marker key={i.id} position={[i.latitude, i.longitude || 3.3792]}>
              <Popup><strong>{i.title}</strong><br />{i.type} · {i.priority}<br />{i.location}</Popup>
            </Marker>
          ))}
        </MapContainer>
      </div>

      {filtered.length === 0 ? (
        <p className="empty-row">No incidents match your filters.</p>
      ) : (
        <div className="inc-list">
          {filtered.map((i) => (
            <div key={i.id} className="inc-card">
              <div className="inc-card-head">
                <span className="queue-priority" style={{ background: i.priority === 'Critical' ? 'var(--red)' : i.priority === 'High' ? '#D9772F' : 'var(--amber)' }} />
                <span className="inc-card-title">{i.title}</span>
                <span className="badge badge-active">{i.status}</span>
              </div>
              <p className="topbar-sub">{i.type} · {i.location}{i.lga ? `, ${i.lga}` : ''}</p>
              <p className="topbar-sub">{i.department} · {new Date(i.created_at).toLocaleDateString()}</p>
              <div className="route-line">
                <RouteBadge incident={i} />
                {i.routing_note && <span>{i.routing_note}</span>}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  )
}
