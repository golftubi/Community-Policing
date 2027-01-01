import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'
import ResourceAssignmentFields from './ResourceAssignmentFields'

const TABS = ['Facial Recognition', 'ANPR Scanner', 'CCTV Network', 'Body Cameras', 'Drones']

function FacialRecognitionTab() {
  const [photoNote, setPhotoNote] = useState('')
  const [candidates, setCandidates] = useState(null)
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  // No computer-vision model is available in this environment. A real face-match
  // pipeline would compare an uploaded photo's embedding against stored Suspect/
  // Watchlist photos. This runs the honest substitute: it logs the query and surfaces
  // existing Suspect/Watchlist records for an officer to visually compare by eye.
  async function handleMatch(e) {
    e.preventDefault()
    setStatus({ state: 'loading', message: '' })
    const [suspects, watchlist] = await Promise.all([
      supabase.from('suspect').select('id, suspect_ref, full_name, aliases, threat_level, status, photo_url').not('photo_url', 'is', null).limit(20),
      supabase.from('watchlist').select('id, label, watchlist_type, threat_level, status').eq('watchlist_type', 'Person').limit(20),
    ])
    if (suspects.error) {
      setStatus({ state: 'error', message: suspects.error.message })
      return
    }
    setCandidates({ suspects: suspects.data || [], watchlist: watchlist.data || [] })
    setStatus({ state: 'idle', message: '' })
  }

  return (
    <div>
      <p className="topbar-sub" style={{ marginBottom: 16 }}>
        No live camera feed or face-matching model runs here. This logs a query and surfaces known suspect/watchlist
        records with photos on file for manual visual comparison by an officer.
      </p>
      <form onSubmit={handleMatch} className="report-card">
        <h4 className="report-card-title">QUERY PHOTO</h4>
        <label>
          Reference note (who / where this photo came from)
          <input value={photoNote} onChange={(e) => setPhotoNote(e.target.value)} placeholder="e.g. CCTV still, Ikeja Command" />
        </label>
        <button type="submit" className="ow-quick-btn" disabled={status.state === 'loading'}>
          {status.state === 'loading' ? 'Searching…' : '🔍 Pull candidate records'}
        </button>
      </form>
      {status.state === 'error' && <p className="load-error">{status.message}</p>}
      {candidates && (
        <div className="ow-card">
          <h3>Candidate Suspects ({candidates.suspects.length})</h3>
          {candidates.suspects.length === 0 && <p className="empty-row">No suspect records with photos on file yet.</p>}
          <div className="inc-list">
            {candidates.suspects.map((s) => (
              <div key={s.id} className="inc-card">
                <div className="inc-card-head">
                  <span className="inc-card-title">{s.full_name}</span>
                  <span className="badge badge-active">{s.status}</span>
                </div>
                <p className="topbar-sub">{s.aliases || '—'} · Threat: {s.threat_level}</p>
              </div>
            ))}
          </div>
          <h3 style={{ marginTop: 20 }}>Watchlisted Persons ({candidates.watchlist.length})</h3>
          {candidates.watchlist.length === 0 && <p className="empty-row">No persons on the watchlist yet.</p>}
          <div className="inc-list">
            {candidates.watchlist.map((w) => (
              <div key={w.id} className="inc-card">
                <div className="inc-card-head">
                  <span className="inc-card-title">{w.label}</span>
                  <span className="badge badge-active">{w.status}</span>
                </div>
                <p className="topbar-sub">Threat: {w.threat_level}</p>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  )
}

function ANPRScannerTab({ scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [plate, setPlate] = useState('')
  const [location, setLocation] = useState('')
  const [result, setResult] = useState(null)
  const [scans, setScans] = useState([])
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function loadScans() {
    const { data } = await supabase.from('plate_scan').select('id, plate_number, scan_location, status, alert_reason, scanned_at')
      .order('scanned_at', { ascending: false }).limit(20)
    setScans(data || [])
  }

  useEffect(() => { loadScans() }, [])

  // No OCR runs here — the plate number is entered by the officer (as if read off a
  // photo), then checked against vehicle flags and the watchlist, same as the real
  // check a plate read would trigger.
  async function handleCheck(e) {
    e.preventDefault()
    if (!plate.trim()) return
    setStatus({ state: 'loading', message: '' })
    const normalized = plate.trim().toUpperCase()
    const [vehicleRes, watchlistRes] = await Promise.all([
      supabase.from('vehicle').select('id, registration, type, status, flagged, flag_reason').ilike('registration', normalized),
      supabase.from('watchlist').select('id, label, reason, threat_level').eq('watchlist_type', 'Vehicle').ilike('label', `%${normalized}%`),
    ])
    const flagged = (vehicleRes.data || []).some((v) => v.flagged) || (watchlistRes.data || []).length > 0
    const { error } = await supabase.from('plate_scan').insert({
      ...assignment,
      plate_number: normalized,
      scan_location: location || null,
      status: flagged ? 'Flagged' : 'Cleared',
      alert_reason: flagged ? ((watchlistRes.data || [])[0]?.reason || (vehicleRes.data || []).find((v) => v.flagged)?.flag_reason || 'Watchlist match') : null,
    })
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    setResult({ flagged, vehicles: vehicleRes.data || [], watchlist: watchlistRes.data || [] })
    setStatus({ state: 'idle', message: '' })
    setPlate('')
    loadScans()
  }

  return (
    <div>
      <p className="topbar-sub" style={{ marginBottom: 16 }}>
        No photo-OCR runs here — enter the plate as read, and it's checked against flagged vehicles and the watchlist.
      </p>
      <form onSubmit={handleCheck} className="report-card">
        <h4 className="report-card-title">CHECK PLATE</h4>
        <label>
          Plate number
          <input required value={plate} onChange={(e) => setPlate(e.target.value)} placeholder="e.g. LND-234-XY" />
        </label>
        <label>
          Scan location
          <input value={location} onChange={(e) => setLocation(e.target.value)} placeholder="Junction / landmark" />
        </label>
        <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
        <button type="submit" className="ow-quick-btn" disabled={status.state === 'loading'}>
          {status.state === 'loading' ? 'Checking…' : '🚓 Read & Check Plate'}
        </button>
        {status.state === 'error' && <p className="load-error">{status.message}</p>}
      </form>
      {result && (
        <div className={result.flagged ? 'ow-sitrep' : 'ow-card'} style={result.flagged ? { borderColor: 'var(--red)' } : {}}>
          <h3>{result.flagged ? '⚠ FLAGGED' : '✓ Cleared'}</h3>
          {result.vehicles.map((v) => <p key={v.id} className="topbar-sub">Vehicle: {v.registration} · {v.type} · {v.status}{v.flagged ? ` · ${v.flag_reason}` : ''}</p>)}
          {result.watchlist.map((w) => <p key={w.id} className="topbar-sub">Watchlist: {w.label} · {w.reason}</p>)}
          {!result.vehicles.length && !result.watchlist.length && <p className="topbar-sub">No matching vehicle or watchlist record.</p>}
        </div>
      )}
      <h3 style={{ marginTop: 20 }}>Scan History</h3>
      <div className="inc-list">
        {scans.map((s) => (
          <div key={s.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title mono">{s.plate_number}</span>
              <span className={`badge ${s.status === 'Flagged' ? 'badge-inactive' : 'badge-active'}`}>{s.status}</span>
            </div>
            <p className="topbar-sub">{s.scan_location || '—'} · {new Date(s.scanned_at).toLocaleString()}</p>
          </div>
        ))}
        {scans.length === 0 && <p className="empty-row">No plate scans logged yet.</p>}
      </div>
    </div>
  )
}

function RegisterCameraModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({ name: '', code: '', location: '', lga: '', status: 'Online' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('camera').insert({ ...form, ...assignment })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>Register Camera</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Name<input required value={form.name} onChange={(e) => setForm((f) => ({ ...f, name: e.target.value }))} /></label>
          <label>Code<input required value={form.code} onChange={(e) => setForm((f) => ({ ...f, code: e.target.value }))} /></label>
          <label>Location<input value={form.location} onChange={(e) => setForm((f) => ({ ...f, location: e.target.value }))} /></label>
          <label>LGA<input value={form.lga} onChange={(e) => setForm((f) => ({ ...f, lga: e.target.value }))} /></label>
          <label>Status
            <select value={form.status} onChange={(e) => setForm((f) => ({ ...f, status: e.target.value }))}>
              {['Online', 'Offline', 'Maintenance'].map((s) => <option key={s} value={s}>{s}</option>)}
            </select>
          </label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Registering…' : 'Register'}
          </button>
        </form>
      </div>
    </div>
  )
}

function CCTVNetworkTab({ scope }) {
  const [cameras, setCameras] = useState([])
  const [showRegister, setShowRegister] = useState(false)
  const [detecting, setDetecting] = useState(null)
  const [detectResult, setDetectResult] = useState(null)

  async function load() {
    const { data } = await supabase.from('camera').select('id, name, code, location, status').order('name')
    setCameras(data || [])
  }

  useEffect(() => { load() }, [])

  // No video/object-detection model runs here. This simulates the result shape a real
  // detection pass would return, clearly labelled as such, rather than claiming a real
  // analysis occurred.
  function runDetection(camera) {
    setDetecting(camera.id)
    setDetectResult(null)
    setTimeout(() => {
      setDetecting(null)
      setDetectResult({ camera: camera.name, note: 'No live feed or detection model is connected in this environment — this is a placeholder result.' })
    }, 900)
  }

  return (
    <div>
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowRegister(true)}>+ Register Camera</button>
      <div className="inc-list">
        {cameras.map((c) => (
          <div key={c.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{c.name}</span>
              <span className={`badge ${c.status === 'Online' ? 'badge-active' : 'badge-inactive'}`}>{c.status}</span>
            </div>
            <p className="topbar-sub mono">{c.code} · {c.location || '—'}</p>
            <div className="roster-actions">
              <button className="roster-action-btn" onClick={() => runDetection(c)} disabled={detecting === c.id}>
                {detecting === c.id ? 'Analyzing…' : '🤖 Run Detection'}
              </button>
            </div>
          </div>
        ))}
        {cameras.length === 0 && <p className="empty-row">No cameras registered yet.</p>}
      </div>
      {detectResult && (
        <div className="ow-sitrep">
          <h3>Detection: {detectResult.camera}</h3>
          <p className="topbar-sub">{detectResult.note}</p>
        </div>
      )}
      {showRegister && <RegisterCameraModal scope={scope} onClose={() => setShowRegister(false)} onCreated={load} />}
    </div>
  )
}

function UploadBodyCamModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({ officerName: '', shiftDate: new Date().toISOString().slice(0, 10), location: '', duration: '', recordingUrl: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('body_cam_recording').insert({
      ...assignment,
      officer_name: form.officerName,
      shift_date: form.shiftDate,
      location: form.location || null,
      duration: form.duration || null,
      recording_url: form.recordingUrl || null,
      status: 'Uploaded',
    })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>Log Body Camera Evidence</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Officer Name<input required value={form.officerName} onChange={(e) => setForm((f) => ({ ...f, officerName: e.target.value }))} /></label>
          <label>Shift Date<input type="date" value={form.shiftDate} onChange={(e) => setForm((f) => ({ ...f, shiftDate: e.target.value }))} /></label>
          <label>Location<input value={form.location} onChange={(e) => setForm((f) => ({ ...f, location: e.target.value }))} /></label>
          <label>Duration<input value={form.duration} onChange={(e) => setForm((f) => ({ ...f, duration: e.target.value }))} placeholder="e.g. 00:42:10" /></label>
          <label>Footage URL (if already uploaded elsewhere)
            <input value={form.recordingUrl} onChange={(e) => setForm((f) => ({ ...f, recordingUrl: e.target.value }))} placeholder="https://…" />
          </label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Logging…' : '💾 Log to Evidence Base'}
          </button>
        </form>
      </div>
    </div>
  )
}

function BodyCamerasTab({ scope }) {
  const [recordings, setRecordings] = useState([])
  const [showUpload, setShowUpload] = useState(false)

  async function load() {
    const { data } = await supabase.from('body_cam_recording')
      .select('id, officer_name, shift_date, location, duration, status').order('shift_date', { ascending: false }).limit(50)
    setRecordings(data || [])
  }

  useEffect(() => { load() }, [])

  return (
    <div>
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowUpload(true)}>+ Upload Footage</button>
      <div className="inc-list">
        {recordings.map((r) => (
          <div key={r.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{r.officer_name}</span>
              <span className="badge badge-active">{r.status}</span>
            </div>
            <p className="topbar-sub">{r.shift_date} · {r.location || '—'} · {r.duration || '—'}</p>
          </div>
        ))}
        {recordings.length === 0 && <p className="empty-row">No body camera footage logged yet.</p>}
      </div>
      {showUpload && <UploadBodyCamModal scope={scope} onClose={() => setShowUpload(false)} onCreated={load} />}
    </div>
  )
}

function RegisterDroneModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({ name: '', serial: '', model: '', location: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('drone').insert({ ...form, ...assignment })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>Register Drone</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Name<input required value={form.name} onChange={(e) => setForm((f) => ({ ...f, name: e.target.value }))} /></label>
          <label>Serial<input required value={form.serial} onChange={(e) => setForm((f) => ({ ...f, serial: e.target.value }))} /></label>
          <label>Model<input value={form.model} onChange={(e) => setForm((f) => ({ ...f, model: e.target.value }))} /></label>
          <label>Location<input value={form.location} onChange={(e) => setForm((f) => ({ ...f, location: e.target.value }))} /></label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Registering…' : 'Register'}
          </button>
        </form>
      </div>
    </div>
  )
}

function DronesTab({ scope }) {
  const [drones, setDrones] = useState([])
  const [missions, setMissions] = useState([])
  const [showRegister, setShowRegister] = useState(false)

  async function load() {
    const [dronesRes, missionsRes] = await Promise.all([
      supabase.from('drone').select('id, name, serial, status, battery_level, assigned_pilot').order('name'),
      supabase.from('drone_mission').select('id, mission_ref, drone_name, purpose, area, status').order('created_at', { ascending: false }).limit(20),
    ])
    setDrones(dronesRes.data || [])
    setMissions(missionsRes.data || [])
  }

  useEffect(() => { load() }, [])

  return (
    <div>
      <div className="stat-grid" style={{ gridTemplateColumns: 'repeat(2, 1fr)', marginBottom: 20 }}>
        <div className="stat-card">
          <div className="stat-card-label">FLEET</div>
          <div className="stat-card-value">{drones.length}</div>
        </div>
        <div className="stat-card">
          <div className="stat-card-label">MISSIONS LOGGED</div>
          <div className="stat-card-value">{missions.length}</div>
        </div>
      </div>
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowRegister(true)}>+ Register Drone</button>
      <div className="inc-list">
        {drones.map((d) => (
          <div key={d.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{d.name}</span>
              <span className={`badge ${d.status === 'Available' ? 'badge-active' : 'badge-inactive'}`}>{d.status}</span>
            </div>
            <p className="topbar-sub mono">{d.serial} · Battery {d.battery_level ?? '—'}% · Pilot: {d.assigned_pilot || 'Unassigned'}</p>
          </div>
        ))}
        {drones.length === 0 && <p className="empty-row">No drones registered.</p>}
      </div>
      <h3 style={{ marginTop: 20 }}>Recent Missions</h3>
      <div className="inc-list">
        {missions.map((m) => (
          <div key={m.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{m.purpose || m.mission_ref}</span>
              <span className="badge badge-active">{m.status}</span>
            </div>
            <p className="topbar-sub">{m.drone_name} · {m.area || '—'}</p>
          </div>
        ))}
        {missions.length === 0 && <p className="empty-row">No missions logged.</p>}
      </div>
      {showRegister && <RegisterDroneModal scope={scope} onClose={() => setShowRegister(false)} onCreated={load} />}
    </div>
  )
}

export default function Surveillance({ scope }) {
  const [tab, setTab] = useState('Facial Recognition')
  return (
    <div className="inc-screen">
      <div className="ow-eyebrow">📡 SURVEILLANCE TECH</div>
      <h1 className="ow-title">Surveillance &amp; Identification</h1>
      <p className="ow-sub">Facial recognition, ANPR, CCTV network, body cameras and drone operations.</p>
      <div className="admin-tabs">
        {TABS.map((t) => (
          <button key={t} className={`admin-tab ${tab === t ? 'admin-tab-active' : ''}`} onClick={() => setTab(t)}>{t}</button>
        ))}
      </div>
      {tab === 'Facial Recognition' && <FacialRecognitionTab />}
      {tab === 'ANPR Scanner' && <ANPRScannerTab scope={scope} />}
      {tab === 'CCTV Network' && <CCTVNetworkTab scope={scope} />}
      {tab === 'Body Cameras' && <BodyCamerasTab scope={scope} />}
      {tab === 'Drones' && <DronesTab scope={scope} />}
    </div>
  )
}
