import { useState } from 'react'
import { supabase } from './supabaseClient'

const RANGES = { Daily: 1, Weekly: 7, Monthly: 30 }

export default function Reports() {
  const [range, setRange] = useState('Daily')
  const [report, setReport] = useState(null)
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function generate() {
    setStatus({ state: 'loading', message: '' })
    const since = new Date()
    since.setDate(since.getDate() - RANGES[range])
    const [incidents, cases, ob] = await Promise.all([
      supabase.from('incident').select('type, priority, department, status, created_at').gte('created_at', since.toISOString()),
      supabase.from('case').select('classification, priority, status, open_date').gte('open_date', since.toISOString().slice(0, 10)),
      supabase.from('occurrence_book').select('entry_type, occurred_at').gte('occurred_at', since.toISOString()),
    ])
    if (incidents.error) { setStatus({ state: 'error', message: incidents.error.message }); return }
    const incRows = incidents.data || []
    const caseRows = cases.data || []
    const obRows = ob.data || []
    const byType = {}
    incRows.forEach((r) => { byType[r.type] = (byType[r.type] || 0) + 1 })
    const critical = incRows.filter((r) => r.priority === 'Critical').length
    const resolved = incRows.filter((r) => r.status === 'Resolved' || r.status === 'Closed').length
    setReport({
      range, since: since.toLocaleDateString(), totalIncidents: incRows.length, critical, resolved,
      totalCases: caseRows.length, totalObEntries: obRows.length, byType,
    })
    setStatus({ state: 'idle', message: '' })
  }

  return (
    <div className="ow-screen">
      <div className="ow-eyebrow">📄 REPORTS</div>
      <h1 className="ow-title">Crime Trend Reports</h1>
      <p className="ow-sub">Generate a summary report without manual tallying.</p>

      <div className="filter-bar">
        <select className="filter-select" value={range} onChange={(e) => setRange(e.target.value)}>
          {Object.keys(RANGES).map((r) => <option key={r} value={r}>{r}</option>)}
        </select>
        <button className="ow-quick-btn" style={{ width: 'auto' }} onClick={generate} disabled={status.state === 'loading'}>
          {status.state === 'loading' ? 'Generating…' : 'Generate'}
        </button>
      </div>
      {status.state === 'error' && <p className="load-error">{status.message}</p>}

      {report && (
        <>
          <div className="ow-sitrep">
            <div className="ow-sitrep-head">📋 {report.range.toUpperCase()} REPORT</div>
            <p className="ow-sitrep-date">Since {report.since}</p>
            <div className="ow-sitrep-row"><span>Total incidents</span><span className="mono">{report.totalIncidents}</span></div>
            <div className="ow-sitrep-row"><span>Critical priority</span><span className="mono">{report.critical}</span></div>
            <div className="ow-sitrep-row"><span>Resolved / closed</span><span className="mono">{report.resolved}</span></div>
            <div className="ow-sitrep-row"><span>Cases opened</span><span className="mono">{report.totalCases}</span></div>
            <div className="ow-sitrep-row"><span>Occurrence book entries</span><span className="mono">{report.totalObEntries}</span></div>
          </div>
          <div className="ow-card">
            <h3>Incidents by Type</h3>
            {Object.keys(report.byType).length === 0 && <p className="empty-row">No incidents in this period.</p>}
            {Object.entries(report.byType).sort((a, b) => b[1] - a[1]).map(([type, count]) => (
              <div key={type} className="ow-sitrep-row"><span>{type}</span><span className="mono">{count}</span></div>
            ))}
          </div>
        </>
      )}
    </div>
  )
}
