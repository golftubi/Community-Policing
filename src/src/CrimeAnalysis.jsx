import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'

function Bar({ label, value, max }) {
  const pct = max > 0 ? Math.round((value / max) * 100) : 0
  return (
    <div className="dept-bar-row">
      <div className="dept-bar-head"><span>{label}</span><span className="mono">{value}</span></div>
      <div className="dept-bar-track"><div className="dept-bar-fill" style={{ width: `${pct}%` }} /></div>
    </div>
  )
}

export default function CrimeAnalysis() {
  const [byType, setByType] = useState({})
  const [byLga, setByLga] = useState({})
  const [byPriority, setByPriority] = useState({})
  const [total, setTotal] = useState(0)
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    async function load() {
      const { data, error } = await supabase.from('incident').select('type, lga, priority')
      if (error) { setLoadError(error.message); return }
      const rows = data || []
      setTotal(rows.length)
      const tCounts = {}, lCounts = {}, pCounts = {}
      rows.forEach((r) => {
        if (r.type) tCounts[r.type] = (tCounts[r.type] || 0) + 1
        if (r.lga) lCounts[r.lga] = (lCounts[r.lga] || 0) + 1
        if (r.priority) pCounts[r.priority] = (pCounts[r.priority] || 0) + 1
      })
      setByType(tCounts)
      setByLga(lCounts)
      setByPriority(pCounts)
    }
    load()
  }, [])

  if (loadError) return <p className="load-error">Could not load analysis: {loadError}</p>

  const typeEntries = Object.entries(byType).sort((a, b) => b[1] - a[1])
  const lgaEntries = Object.entries(byLga).sort((a, b) => b[1] - a[1]).slice(0, 8)
  const maxType = Math.max(1, ...typeEntries.map(([, v]) => v))
  const maxLga = Math.max(1, ...lgaEntries.map(([, v]) => v))

  return (
    <div className="ow-screen">
      <div className="ow-eyebrow">📊 CRIME ANALYSIS</div>
      <h1 className="ow-title">Crime Analysis</h1>
      <p className="ow-sub">{total} incidents on record · breakdown by type, LGA and priority.</p>

      <div className="ow-card">
        <h3>By Incident Type</h3>
        {typeEntries.length === 0 && <p className="empty-row">No incident data yet.</p>}
        {typeEntries.map(([type, count]) => <Bar key={type} label={type} value={count} max={maxType} />)}
      </div>

      <div className="ow-card">
        <h3>By LGA (Top 8)</h3>
        {lgaEntries.length === 0 && <p className="empty-row">No LGA data yet.</p>}
        {lgaEntries.map(([lga, count]) => <Bar key={lga} label={lga} value={count} max={maxLga} />)}
      </div>

      <div className="ow-card">
        <h3>By Priority</h3>
        {['Critical', 'High', 'Medium', 'Low'].map((p) => (
          <Bar key={p} label={p} value={byPriority[p] || 0} max={Math.max(1, ...Object.values(byPriority))} />
        ))}
      </div>
    </div>
  )
}
