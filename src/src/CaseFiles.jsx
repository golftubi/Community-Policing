import { useEffect, useMemo, useState } from 'react'
import { supabase } from './supabaseClient'
import ResourceAssignmentFields from './ResourceAssignmentFields'

const CLASSIFICATIONS = [
  'Surveillance','Undercover Operation','Informant Report','Threat Assessment',
  'Counter-terrorism','Financial Crime','Organized Crime','Other',
]
const PRIORITIES = ['Low', 'Medium', 'High', 'Critical']
const CLEARANCES = ['Restricted', 'Confidential', 'Secret']

function RegisterCaseModal({ onClose, onCreated, scope }) {
  const [assignment, setAssignment] = useState({ department: 'Intelligence', division_id: '', command_id: '' })
  const [form, setForm] = useState({
    title: '', classification: 'Surveillance', priority: 'Medium', clearance: 'Confidential',
    openDate: new Date().toISOString().slice(0, 10), leadInvestigator: '', summary: '',
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  function set(field, value) {
    setForm((f) => ({ ...f, [field]: value }))
  }

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { data: userData } = await supabase.auth.getUser()
    const { error } = await supabase.from('case').insert({
      ...assignment,
      title: form.title,
      classification: form.classification,
      priority: form.priority,
      clearance_level: form.clearance,
      open_date: form.openDate,
      lead_officer_name: form.leadInvestigator || null,
      summary: form.summary,
      status: 'Open',
      created_by: userData?.user?.id || null,
    })
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    onCreated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head">
          <h2>Register New Case</h2>
          <button className="sheet-close" onClick={onClose}>✕</button>
        </div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>
            Title *
            <input required value={form.title} onChange={(e) => set('title', e.target.value)} />
          </label>
          <div className="sheet-form-row">
            <label>
              Classification
              <select value={form.classification} onChange={(e) => set('classification', e.target.value)}>
                {CLASSIFICATIONS.map((c) => <option key={c} value={c}>{c}</option>)}
              </select>
            </label>
            <label>
              Priority
              <select value={form.priority} onChange={(e) => set('priority', e.target.value)}>
                {PRIORITIES.map((p) => <option key={p} value={p}>{p}</option>)}
              </select>
            </label>
          </div>
          <div className="sheet-form-row">
            <label>
              Clearance
              <select value={form.clearance} onChange={(e) => set('clearance', e.target.value)}>
                {CLEARANCES.map((c) => <option key={c} value={c}>{c}</option>)}
              </select>
            </label>
            <label>
              Open Date
              <input type="date" value={form.openDate} onChange={(e) => set('openDate', e.target.value)} />
            </label>
          </div>
          <label>
            Lead Investigator
            <input value={form.leadInvestigator} onChange={(e) => set('leadInvestigator', e.target.value)} placeholder="Unassigned" />
          </label>
          <label>
            Summary *
            <textarea required rows={4} value={form.summary} onChange={(e) => set('summary', e.target.value)} />
          </label>
          <ResourceAssignmentFields scope={scope} value={assignment} onChange={setAssignment} />
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Registering…' : '+ Register Case'}
          </button>
        </form>
      </div>
    </div>
  )
}

const CASE_DETAIL_TABS = ['Summary', 'Timeline', 'Evidence']

function CaseDetail({ caseFile, onBack }) {
  const [tab, setTab] = useState('Summary')
  const [notes, setNotes] = useState([])
  const [evidence, setEvidence] = useState([])
  const [newNote, setNewNote] = useState('')
  const [newEvidence, setNewEvidence] = useState({ title: '', type: 'Document', fileUrl: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function loadNotes() {
    const { data } = await supabase.from('case_note').select('id, note, entry_type, author_name, created_at')
      .eq('case_id', caseFile.id).order('created_at', { ascending: false })
    setNotes(data || [])
  }

  async function loadEvidence() {
    const { data } = await supabase.from('evidence').select('id, title, type, file_url, disposition, collected_date')
      .eq('case_id', caseFile.id).order('created_at', { ascending: false })
    setEvidence(data || [])
  }

  useEffect(() => { loadNotes(); loadEvidence() }, [caseFile.id])

  async function addNote(e) {
    e.preventDefault()
    if (!newNote.trim()) return
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('case_note').insert({
      case_id: caseFile.id, case_ref: caseFile.case_ref, note: newNote, entry_type: 'Update',
    })
    setStatus({ state: 'idle', message: '' })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    setNewNote('')
    loadNotes()
  }

  async function addEvidence(e) {
    e.preventDefault()
    if (!newEvidence.title.trim()) return
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('evidence').insert({
      case_id: caseFile.id, case_ref: caseFile.case_ref, title: newEvidence.title,
      type: newEvidence.type, file_url: newEvidence.fileUrl || null, disposition: 'In Custody',
    })
    setStatus({ state: 'idle', message: '' })
    if (error) { setStatus({ state: 'error', message: error.message }); return }
    setNewEvidence({ title: '', type: 'Document', fileUrl: '' })
    loadEvidence()
  }

  return (
    <div className="inc-screen">
      <button className="roster-action-btn" style={{ marginBottom: 14 }} onClick={onBack}>← Back to Case Files</button>
      <div className="ow-eyebrow">🗂 CASE FILE</div>
      <h1 className="ow-title">{caseFile.title}</h1>
      <p className="ow-sub">{caseFile.classification} · {caseFile.priority} priority · {caseFile.clearance_level} · Opened {caseFile.open_date}</p>

      <div className="admin-tabs">
        {CASE_DETAIL_TABS.map((t) => (
          <button key={t} className={`admin-tab ${tab === t ? 'admin-tab-active' : ''}`} onClick={() => setTab(t)}>{t}</button>
        ))}
      </div>

      {tab === 'Summary' && (
        <div className="ow-card">
          <h3>Case Summary</h3>
          <p className="topbar-sub">{caseFile.summary || 'No summary on file.'}</p>
          <div className="ow-sitrep-row"><span>Lead Officer</span><span>{caseFile.lead_officer_name || 'Unassigned'}</span></div>
          <div className="ow-sitrep-row"><span>Status</span><span>{caseFile.status}</span></div>
        </div>
      )}

      {tab === 'Timeline' && (
        <div>
          <form onSubmit={addNote} className="report-card">
            <h4 className="report-card-title">ADD TIMELINE ENTRY</h4>
            <textarea rows={3} value={newNote} onChange={(e) => setNewNote(e.target.value)} placeholder="What happened…" />
            {status.state === 'error' && <p className="load-error">{status.message}</p>}
            <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
              {status.state === 'submitting' ? 'Adding…' : '+ Add Entry'}
            </button>
          </form>
          <div className="ob-ledger">
            {notes.map((n) => (
              <div key={n.id} className="ob-entry">
                <div className="ob-entry-header">
                  <span className="ob-entry-type">{n.entry_type}</span>
                  <span className="topbar-sub">{n.author_name || 'Unknown'}</span>
                  <span className="ob-entry-time mono">{new Date(n.created_at).toLocaleString()}</span>
                </div>
                <p className="ob-entry-narrative">{n.note}</p>
              </div>
            ))}
            {notes.length === 0 && <p className="empty-row">No timeline entries yet.</p>}
          </div>
        </div>
      )}

      {tab === 'Evidence' && (
        <div>
          <form onSubmit={addEvidence} className="report-card">
            <h4 className="report-card-title">LOG EVIDENCE</h4>
            <label>Title
              <input value={newEvidence.title} onChange={(e) => setNewEvidence((f) => ({ ...f, title: e.target.value }))} />
            </label>
            <label>Type
              <select value={newEvidence.type} onChange={(e) => setNewEvidence((f) => ({ ...f, type: e.target.value }))}>
                {['Document', 'Photo', 'Video', 'Audio', 'Statement', 'Physical Item', 'Other'].map((t) => <option key={t} value={t}>{t}</option>)}
              </select>
            </label>
            <label>File URL (if any)
              <input value={newEvidence.fileUrl} onChange={(e) => setNewEvidence((f) => ({ ...f, fileUrl: e.target.value }))} placeholder="https://…" />
            </label>
            {status.state === 'error' && <p className="load-error">{status.message}</p>}
            <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
              {status.state === 'submitting' ? 'Logging…' : '+ Log Evidence'}
            </button>
          </form>
          <div className="inc-list">
            {evidence.map((e) => (
              <div key={e.id} className="inc-card">
                <div className="inc-card-head">
                  <span className="inc-card-title">{e.title}</span>
                  <span className="badge badge-active">{e.disposition}</span>
                </div>
                <p className="topbar-sub">{e.type} · {e.collected_date || '—'}</p>
              </div>
            ))}
            {evidence.length === 0 && <p className="empty-row">No evidence logged yet.</p>}
          </div>
        </div>
      )}
    </div>
  )
}

export default function CaseFiles({ scope }) {
  const [cases, setCases] = useState([])
  const [search, setSearch] = useState('')
  const [showRegister, setShowRegister] = useState(false)
  const [loadError, setLoadError] = useState('')
  const [selectedCase, setSelectedCase] = useState(null)

  async function load() {
    const { data, error } = await supabase
      .from('case')
      .select('id, case_ref, title, classification, priority, status, clearance_level, lead_officer_name, open_date, summary')
      .order('open_date', { ascending: false })
    if (error) {
      setLoadError(error.message)
      return
    }
    setCases(data || [])
  }

  useEffect(() => { load() }, [])

  const filtered = useMemo(() => {
    if (!search) return cases
    const q = search.toLowerCase()
    return cases.filter((c) =>
      c.title.toLowerCase().includes(q) ||
      (c.case_ref || '').toLowerCase().includes(q) ||
      c.classification.toLowerCase().includes(q) ||
      (c.lead_officer_name || '').toLowerCase().includes(q)
    )
  }, [cases, search])

  if (loadError) return <p className="load-error">Could not load case files: {loadError}</p>

  if (selectedCase) {
    return <CaseDetail caseFile={selectedCase} onBack={() => setSelectedCase(null)} />
  }

  return (
    <div className="inc-screen">
      <div className="ow-eyebrow">🗂 DIGITAL CASE MANAGEMENT</div>
      <h1 className="ow-title">Case Files</h1>
      <p className="ow-sub">{cases.length} cases on record. Click a file to manage evidence, timeline and workflow.</p>

      <button className="ow-quick-btn inc-report-btn" onClick={() => setShowRegister(true)}>+ Register Case</button>

      <input
        className="sheet-search"
        placeholder="Search case title, ref, classification, lead officer…"
        value={search}
        onChange={(e) => setSearch(e.target.value)}
      />

      {filtered.length === 0 ? (
        <div className="cf-empty">
          <div className="cf-empty-icon">🔒</div>
          <p>No case files found.</p>
        </div>
      ) : (
        <div className="inc-list">
          {filtered.map((c) => (
            <div key={c.id} className="inc-card" style={{ cursor: 'pointer' }} onClick={() => setSelectedCase(c)}>
              <div className="inc-card-head">
                <span className="inc-card-title">{c.title}</span>
                <span className="badge badge-active">{c.status}</span>
              </div>
              <p className="topbar-sub">{c.classification} · {c.priority} priority · {c.clearance_level}</p>
              <p className="topbar-sub">Lead: {c.lead_officer_name || 'Unassigned'} · Opened {c.open_date}</p>
            </div>
          ))}
        </div>
      )}

      {showRegister && (
        <RegisterCaseModal scope={scope} onClose={() => setShowRegister(false)} onCreated={load} />
      )}
    </div>
  )
}
