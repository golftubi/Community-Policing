import { useCallback, useEffect, useState } from 'react'
import { supabase } from './supabaseClient'

const DEPARTMENTS = ['Operations', 'Intelligence', 'Admin']
const PRIORITIES = ['Low', 'Medium', 'High', 'Critical']
const REJECTION_REASONS = [
  { value: 'duplicate', label: 'Duplicate report' },
  { value: 'spam', label: 'Spam / abuse' },
  { value: 'false_report', label: 'False or fabricated report' },
  { value: 'outside_jurisdiction', label: 'Outside Lagos jurisdiction' },
  { value: 'other', label: 'Other (explain)' },
]

function candidateLabel(report) {
  if (report.candidate_source === 'gps_polygon') return 'GPS boundary candidate'
  if (report.candidate_source === 'address_text') return 'Written-address suggestion only'
  return 'No geographic candidate'
}

export default function CitizenReports() {
  const [reports, setReports] = useState([])
  const [commands, setCommands] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [notice, setNotice] = useState('')
  const [selectedCommands, setSelectedCommands] = useState({})
  const [departments, setDepartments] = useState({})
  const [priorities, setPriorities] = useState({})
  const [reviewNotes, setReviewNotes] = useState({})
  const [rejectReasons, setRejectReasons] = useState({})
  const [rejectNotes, setRejectNotes] = useState({})
  const [busyId, setBusyId] = useState(null)

  const load = useCallback(async () => {
    setLoading(true)
    setError('')
    const [queueResult, commandResult] = await Promise.all([
      supabase.rpc('list_citizen_report_queue'),
      supabase.from('command').select('id,name,type,division_id,division_name').order('name'),
    ])
    if (queueResult.error) setError(queueResult.error.message)
    else setReports(queueResult.data || [])
    if (commandResult.error) setError((current) => current || commandResult.error.message)
    else setCommands(commandResult.data || [])
    setLoading(false)
  }, [])

  useEffect(() => { load() }, [load])

  async function confirm(report) {
    const commandId = selectedCommands[report.intake_id] ?? report.candidate_command_id ?? ''
    const note = reviewNotes[report.intake_id] || ''
    if (!commandId) {
      setError('Select the correct Command before confirming this report.')
      return
    }
    if ((!report.candidate_command_id || commandId !== report.candidate_command_id) && !note.trim()) {
      setError('A review note is required when manually assigning or overriding the suggested location.')
      return
    }
    setBusyId(report.intake_id)
    setError('')
    setNotice('')
    const { data, error: rpcError } = await supabase.rpc('confirm_citizen_report', {
      p_intake_id: report.intake_id,
      p_command_id: commandId,
      p_department: departments[report.intake_id] || 'Operations',
      p_priority: priorities[report.intake_id] || 'Medium',
      p_review_note: note.trim() || null,
    })
    setBusyId(null)
    if (rpcError) {
      setError(rpcError.message)
      return
    }
    setNotice(`Report ${data?.reference || report.reference_code} confirmed and added to the operational incident register.`)
    await load()
  }

  async function reject(report) {
    const reason = rejectReasons[report.intake_id] || ''
    const note = rejectNotes[report.intake_id] || ''
    if (!reason) {
      setError('Select a reason before rejecting a report.')
      return
    }
    if (reason === 'other' && !note.trim()) {
      setError('Add a short explanation for the selected Other reason.')
      return
    }
    setBusyId(report.intake_id)
    setError('')
    setNotice('')
    const { data, error: rpcError } = await supabase.rpc('reject_citizen_report', {
      p_intake_id: report.intake_id,
      p_reason_code: reason,
      p_review_note: note.trim() || null,
    })
    setBusyId(null)
    if (rpcError) {
      setError(rpcError.message)
      return
    }
    setNotice(`Report ${data?.reference || report.reference_code} has been rejected with an audit record.`)
    await load()
  }

  return (
    <div className="citizen-review-screen">
      <div className="citizen-review-head">
        <div>
          <div className="ow-eyebrow">STATE OVERWATCH · CITIZEN INTAKE</div>
          <h1 className="ow-title">Citizen Reports</h1>
          <p className="ow-sub">Review GPS location evidence, confirm the correct Division and Command, then release the report into the operational incident register.</p>
        </div>
        <button className="ob-verify-btn" onClick={load} disabled={loading}>Refresh queue</button>
      </div>

      <div className="citizen-review-policy">
        <strong>Interim GPS routing policy</strong>
        <span>GPS coordinates are the primary location evidence. Only an active, validated boundary can create a GPS polygon candidate. No nearest-centroid guess is auto-assigned. Every report remains in this review queue until a State Overwatch reviewer confirms its Command.</span>
      </div>

      {error && <div className="citizen-review-error">{error}</div>}
      {notice && <div className="citizen-review-notice">{notice}</div>}

      <div className="citizen-review-count">{loading ? 'Loading reports…' : `${reports.length} pending report${reports.length === 1 ? '' : 's'}`}</div>

      {loading ? <div className="cf-empty">Loading citizen report queue…</div> : reports.length === 0 ? (
        <div className="cf-empty">
          <div className="cf-empty-icon">📭</div>
          No pending citizen reports.
          <p className="topbar-sub">New submissions from the staging Citizen Portal will appear here.</p>
        </div>
      ) : (
        <div className="citizen-review-list">
          {reports.map((report) => {
            const selected = selectedCommands[report.intake_id] ?? report.candidate_command_id ?? ''
            const changed = Boolean(report.candidate_command_id && selected && selected !== report.candidate_command_id)
            const needsNote = !report.candidate_command_id || changed
            const isBusy = busyId === report.intake_id
            return (
              <article className="citizen-review-card" key={report.intake_id}>
                <div className="citizen-review-card-head">
                  <div>
                    <div className="citizen-reference">{report.reference_code}</div>
                    <h3>{report.incident_type}</h3>
                  </div>
                  <span className="citizen-pending-tag">Pending location review</span>
                </div>

                <p className="citizen-description">{report.description}</p>

                <div className="citizen-review-grid">
                  <div><span>Written address</span><strong>{report.written_address}</strong></div>
                  <div><span>LGA / LCDA supplied</span><strong>{report.lga_text || 'Not supplied'}</strong></div>
                  <div><span>Reporter</span><strong>{report.anonymous ? 'Anonymous' : (report.reporter_display_name || 'Name not supplied')}</strong></div>
                  <div><span>Contact phone (restricted)</span><strong>{report.reporter_phone}</strong></div>
                  <div><span>GPS accuracy</span><strong>{report.latitude == null ? 'No GPS fix' : `±${Math.round(Number(report.gps_accuracy_m))} m`}</strong></div>
                  <div><span>Received</span><strong>{new Date(report.created_at).toLocaleString()}</strong></div>
                </div>

                <div className="citizen-gps-panel">
                  <div>
                    <span>GPS / geographic candidate</span>
                    <strong>{candidateLabel(report)}</strong>
                    {report.candidate_command_name && <small>{report.candidate_command_name} Command · {report.candidate_division_name} Division</small>}
                    {report.routing_status === 'gps_low_accuracy' && <small>Accuracy exceeded the interim matching threshold; manual location review is required.</small>}
                  </div>
                  {report.latitude != null && report.longitude != null && (
                    <a href={`https://www.openstreetmap.org/?mlat=${report.latitude}&mlon=${report.longitude}#map=17/${report.latitude}/${report.longitude}`} target="_blank" rel="noreferrer">
                      Open GPS point ↗
                    </a>
                  )}
                </div>

                <div className="citizen-review-controls">
                  <label>
                    Confirm Command *
                    <select value={selected} onChange={(e) => setSelectedCommands((v) => ({ ...v, [report.intake_id]: e.target.value }))}>
                      <option value="">Select the correct Command</option>
                      {commands.map((command) => (
                        <option key={command.id} value={command.id}>
                          {command.name} · {command.type === 'Local Council Development Area' ? 'LCDA' : 'LGA'} · {command.division_name || 'Division not set'}
                        </option>
                      ))}
                    </select>
                  </label>
                  <div className="citizen-review-two">
                    <label>
                      Receiving department
                      <select value={departments[report.intake_id] || 'Operations'} onChange={(e) => setDepartments((v) => ({ ...v, [report.intake_id]: e.target.value }))}>
                        {DEPARTMENTS.map((department) => <option key={department} value={department}>{department}</option>)}
                      </select>
                    </label>
                    <label>
                      Priority
                      <select value={priorities[report.intake_id] || 'Medium'} onChange={(e) => setPriorities((v) => ({ ...v, [report.intake_id]: e.target.value }))}>
                        {PRIORITIES.map((priority) => <option key={priority} value={priority}>{priority}</option>)}
                      </select>
                    </label>
                  </div>
                  <label>
                    Review note {needsNote ? '*' : '(optional)'}
                    <textarea rows={2} maxLength={500} required={needsNote} value={reviewNotes[report.intake_id] || ''} onChange={(e) => setReviewNotes((v) => ({ ...v, [report.intake_id]: e.target.value }))} placeholder={needsNote ? 'Explain the manual assignment or why the suggested location was overridden.' : 'Add any useful location verification note.'} />
                  </label>
                  <div className="citizen-review-actions">
                    <button className="report-submit" onClick={() => confirm(report)} disabled={isBusy}>{isBusy ? 'Processing…' : 'Confirm Command & create incident'}</button>
                  </div>
                </div>

                <details className="citizen-reject">
                  <summary>Reject report</summary>
                  <div className="citizen-reject-form">
                    <label>
                      Reason
                      <select value={rejectReasons[report.intake_id] || ''} onChange={(e) => setRejectReasons((v) => ({ ...v, [report.intake_id]: e.target.value }))}>
                        <option value="">Select reason</option>
                        {REJECTION_REASONS.map((reason) => <option key={reason.value} value={reason.value}>{reason.label}</option>)}
                      </select>
                    </label>
                    <label>
                      Note {rejectReasons[report.intake_id] === 'other' ? '*' : '(optional)'}
                      <textarea rows={2} maxLength={500} value={rejectNotes[report.intake_id] || ''} onChange={(e) => setRejectNotes((v) => ({ ...v, [report.intake_id]: e.target.value }))} />
                    </label>
                    <button className="roster-action-btn roster-action-danger" onClick={() => reject(report)} disabled={isBusy}>Reject with audit record</button>
                  </div>
                </details>
              </article>
            )
          })}
        </div>
      )}
    </div>
  )
}
