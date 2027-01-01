import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'
import ResourceAssignmentFields from './ResourceAssignmentFields'

const TABS = ['Suspects', 'Watchlist', 'Surveillance Records', 'Informants']

function AddSuspectModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({ fullName: '', aliases: '', threatLevel: 'Medium', status: 'Person of Interest', knownOffenses: '', lastKnownLocation: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('suspect').insert({
      ...assignment,
      full_name: form.fullName,
      aliases: form.aliases || null,
      threat_level: form.threatLevel,
      status: form.status,
      known_offenses: form.knownOffenses || null,
      last_known_location: form.lastKnownLocation || null,
    })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>Add Suspect</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Full Name<input required value={form.fullName} onChange={(e) => setForm((f) => ({ ...f, fullName: e.target.value }))} /></label>
          <label>Aliases<input value={form.aliases} onChange={(e) => setForm((f) => ({ ...f, aliases: e.target.value }))} /></label>
          <div className="sheet-form-row">
            <label>Threat Level
              <select value={form.threatLevel} onChange={(e) => setForm((f) => ({ ...f, threatLevel: e.target.value }))}>
                {['Low', 'Medium', 'High', 'Extreme'].map((t) => <option key={t} value={t}>{t}</option>)}
              </select>
            </label>
            <label>Status
              <select value={form.status} onChange={(e) => setForm((f) => ({ ...f, status: e.target.value }))}>
                {['At Large', 'Person of Interest', 'Under Surveillance', 'Arrested', 'Cleared'].map((s) => <option key={s} value={s}>{s}</option>)}
              </select>
            </label>
          </div>
          <label>Last Known Location<input value={form.lastKnownLocation} onChange={(e) => setForm((f) => ({ ...f, lastKnownLocation: e.target.value }))} /></label>
          <label>Known Offenses<textarea rows={3} value={form.knownOffenses} onChange={(e) => setForm((f) => ({ ...f, knownOffenses: e.target.value }))} /></label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Adding…' : '+ Add Suspect'}
          </button>
        </form>
      </div>
    </div>
  )
}

function SuspectsTab({ scope }) {
  const [suspects, setSuspects] = useState([])
  const [search, setSearch] = useState('')
  const [showAdd, setShowAdd] = useState(false)

  async function load() {
    const { data } = await supabase.from('suspect').select('id, full_name, aliases, threat_level, status, last_known_location').order('full_name')
    setSuspects(data || [])
  }

  useEffect(() => { load() }, [])

  const filtered = suspects.filter((s) => !search || s.full_name.toLowerCase().includes(search.toLowerCase()) || (s.aliases || '').toLowerCase().includes(search.toLowerCase()))

  return (
    <div>
      <input className="sheet-search" placeholder="Search name or alias…" value={search} onChange={(e) => setSearch(e.target.value)} />
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowAdd(true)}>+ Add Suspect</button>
      <div className="inc-list">
        {filtered.map((s) => (
          <div key={s.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{s.full_name}</span>
              <span className={`badge ${s.threat_level === 'Extreme' || s.threat_level === 'High' ? 'badge-inactive' : 'badge-active'}`}>{s.threat_level}</span>
            </div>
            <p className="topbar-sub">{s.aliases || 'No known aliases'} · {s.status}</p>
            <p className="topbar-sub">Last seen: {s.last_known_location || '—'}</p>
          </div>
        ))}
        {filtered.length === 0 && <p className="empty-row">No suspect records match.</p>}
      </div>
      {showAdd && <AddSuspectModal scope={scope} onClose={() => setShowAdd(false)} onCreated={load} />}
    </div>
  )
}

function AddWatchlistModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({ watchlistType: 'Person', label: '', reason: '', threatLevel: 'Medium' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('watchlist').insert({
      ...assignment,
      watchlist_type: form.watchlistType,
      label: form.label,
      reason: form.reason,
      threat_level: form.threatLevel,
      status: 'Active',
    })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>Add to Watchlist</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Type
            <select value={form.watchlistType} onChange={(e) => setForm((f) => ({ ...f, watchlistType: e.target.value }))}>
              {['Person', 'Vehicle', 'Location'].map((t) => <option key={t} value={t}>{t}</option>)}
            </select>
          </label>
          <label>Label<input required value={form.label} onChange={(e) => setForm((f) => ({ ...f, label: e.target.value }))} placeholder="Name, plate, or location" /></label>
          <label>Reason<textarea required rows={3} value={form.reason} onChange={(e) => setForm((f) => ({ ...f, reason: e.target.value }))} /></label>
          <label>Threat Level
            <select value={form.threatLevel} onChange={(e) => setForm((f) => ({ ...f, threatLevel: e.target.value }))}>
              {['Low', 'Medium', 'High', 'Extreme'].map((t) => <option key={t} value={t}>{t}</option>)}
            </select>
          </label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Adding…' : '+ Add to Watchlist'}
          </button>
        </form>
      </div>
    </div>
  )
}

function WatchlistTab({ scope }) {
  const [items, setItems] = useState([])
  const [showAdd, setShowAdd] = useState(false)

  async function load() {
    const { data } = await supabase.from('watchlist').select('id, watchlist_type, label, reason, threat_level, status').order('date_added', { ascending: false })
    setItems(data || [])
  }

  useEffect(() => { load() }, [])

  return (
    <div>
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowAdd(true)}>+ Add to Watchlist</button>
      <div className="inc-list">
        {items.map((w) => (
          <div key={w.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{w.label}</span>
              <span className={`badge ${w.threat_level === 'Extreme' || w.threat_level === 'High' ? 'badge-inactive' : 'badge-active'}`}>{w.threat_level}</span>
            </div>
            <p className="topbar-sub">{w.watchlist_type} · {w.reason}</p>
          </div>
        ))}
        {items.length === 0 && <p className="empty-row">Watchlist is empty.</p>}
      </div>
      {showAdd && <AddWatchlistModal scope={scope} onClose={() => setShowAdd(false)} onCreated={load} />}
    </div>
  )
}

function AddSurveillanceModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: '', division_id: '', command_id: '' })
  const [form, setForm] = useState({
    title: '', surveillanceType: 'Physical Surveillance', subject: '', location: '',
    dateConducted: new Date().toISOString().slice(0, 10), findings: '',
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('surveillance_record').insert({
      ...assignment,
      title: form.title,
      surveillance_type: form.surveillanceType,
      subject: form.subject || null,
      location: form.location || null,
      date_conducted: form.dateConducted,
      findings: form.findings || null,
      status: 'Ongoing',
    })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head"><h2>New Surveillance Record</h2><button className="sheet-close" onClick={onClose}>✕</button></div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>Title<input required value={form.title} onChange={(e) => setForm((f) => ({ ...f, title: e.target.value }))} /></label>
          <label>Type
            <select value={form.surveillanceType} onChange={(e) => setForm((f) => ({ ...f, surveillanceType: e.target.value }))}>
              {['Physical Surveillance', 'Electronic Monitoring', 'Informant Debrief', 'Cyber Surveillance', 'Assets Check'].map((t) => <option key={t} value={t}>{t}</option>)}
            </select>
          </label>
          <label>Subject<input value={form.subject} onChange={(e) => setForm((f) => ({ ...f, subject: e.target.value }))} placeholder="Person / vehicle / location" /></label>
          <label>Location<input value={form.location} onChange={(e) => setForm((f) => ({ ...f, location: e.target.value }))} /></label>
          <label>Date Conducted<input type="date" value={form.dateConducted} onChange={(e) => setForm((f) => ({ ...f, dateConducted: e.target.value }))} /></label>
          <label>Findings<textarea rows={3} value={form.findings} onChange={(e) => setForm((f) => ({ ...f, findings: e.target.value }))} /></label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Saving…' : '+ Record'}
          </button>
        </form>
      </div>
    </div>
  )
}

function SurveillanceRecordsTab({ scope }) {
  const [records, setRecords] = useState([])
  const [showAdd, setShowAdd] = useState(false)

  async function load() {
    const { data } = await supabase.from('surveillance_record').select('id, title, surveillance_type, subject, location, status, date_conducted').order('date_conducted', { ascending: false })
    setRecords(data || [])
  }

  useEffect(() => { load() }, [])

  return (
    <div>
      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowAdd(true)}>+ New Record</button>
      <div className="inc-list">
        {records.map((r) => (
          <div key={r.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{r.title}</span>
              <span className="badge badge-active">{r.status}</span>
            </div>
            <p className="topbar-sub">{r.surveillance_type} · {r.subject || '—'}</p>
            <p className="topbar-sub">{r.location || '—'} · {r.date_conducted}</p>
          </div>
        ))}
        {records.length === 0 && <p className="empty-row">No surveillance records yet.</p>}
      </div>
      {showAdd && <AddSurveillanceModal scope={scope} onClose={() => setShowAdd(false)} onCreated={load} />}
    </div>
  )
}

function InformantsTab() {
  const [informants, setInformants] = useState([])

  useEffect(() => {
    supabase.from('informant').select('id, informant_code, alias, handler_officer_name, reliability_rating, risk_level, status')
      .order('created_at', { ascending: false }).then(({ data }) => setInformants(data || []))
  }, [])

  return (
    <div>
      <p className="topbar-sub" style={{ marginBottom: 16 }}>Informant real identities stay restricted — only the anonymized code and handler are shown here.</p>
      <div className="inc-list">
        {informants.map((i) => (
          <div key={i.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title mono">{i.informant_code}</span>
              <span className="badge badge-active">{i.status}</span>
            </div>
            <p className="topbar-sub">{i.alias || 'No alias on file'} · Handler: {i.handler_officer_name}</p>
            <p className="topbar-sub">Reliability: {i.reliability_rating} · Risk: {i.risk_level}</p>
          </div>
        ))}
        {informants.length === 0 && <p className="empty-row">No informants registered yet.</p>}
      </div>
    </div>
  )
}

export default function Intelligence({ scope }) {
  const [tab, setTab] = useState('Suspects')
  return (
    <div className="inc-screen">
      <div className="ow-eyebrow">🕵 INTELLIGENCE</div>
      <h1 className="ow-title">Intelligence Dashboard</h1>
      <p className="ow-sub">Suspects, watchlist, surveillance records and informant handling.</p>
      <div className="admin-tabs">
        {TABS.map((t) => (
          <button key={t} className={`admin-tab ${tab === t ? 'admin-tab-active' : ''}`} onClick={() => setTab(t)}>{t}</button>
        ))}
      </div>
      {tab === 'Suspects' && <SuspectsTab scope={scope} />}
      {tab === 'Watchlist' && <WatchlistTab scope={scope} />}
      {tab === 'Surveillance Records' && <SurveillanceRecordsTab scope={scope} />}
      {tab === 'Informants' && <InformantsTab />}
    </div>
  )
}
