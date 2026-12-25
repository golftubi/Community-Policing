import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'

export default function Divisions() {
  const [divisions, setDivisions] = useState([])
  const [commandCounts, setCommandCounts] = useState({})
  const [expanded, setExpanded] = useState(null)
  const [commands, setCommands] = useState([])
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    async function load() {
      const { data, error } = await supabase
        .from('division')
        .select('id, name, code, status, officer_count, divisional_commander_name, lgas_covered')
        .order('name')
      if (error) {
        setLoadError(error.message)
        return
      }
      setDivisions(data || [])

      const { data: cmdRows } = await supabase.from('command').select('division_id')
      const counts = {}
      ;(cmdRows || []).forEach((c) => {
        counts[c.division_id] = (counts[c.division_id] || 0) + 1
      })
      setCommandCounts(counts)
    }
    load()
  }, [])

  async function toggleExpand(division) {
    if (expanded === division.id) {
      setExpanded(null)
      return
    }
    setExpanded(division.id)
    const { data } = await supabase
      .from('command')
      .select('id, name, type, officer_count, status')
      .eq('division_id', division.id)
      .order('name')
    setCommands(data || [])
  }

  if (loadError) return <p className="load-error">Could not load divisions: {loadError}</p>

  return (
    <div className="list-screen">
      {divisions.map((d) => (
        <div key={d.id} className="list-block">
          <button className="list-block-header" onClick={() => toggleExpand(d)}>
            <div className="list-block-title">
              <span className="mono">{d.code}</span>
              <span>{d.name}</span>
            </div>
            <div className="list-block-meta">
              <span>{commandCounts[d.id] || 0} commands</span>
              <span className="mono">{d.officer_count ?? 0} officers</span>
              <span className={`badge ${d.status === 'Active' ? 'badge-active' : 'badge-inactive'}`}>{d.status}</span>
              <span className="list-block-chevron">{expanded === d.id ? '▾' : '▸'}</span>
            </div>
          </button>
          {expanded === d.id && (
            <div className="list-block-body">
              <p className="topbar-sub">Commander: {d.divisional_commander_name || 'Not yet assigned'}</p>
              {d.lgas_covered && <p className="topbar-sub">LGAs: {d.lgas_covered}</p>}
              <table className="sub-table">
                <thead>
                  <tr><th>Command</th><th>Type</th><th>Officers</th><th>Status</th></tr>
                </thead>
                <tbody>
                  {commands.map((c) => (
                    <tr key={c.id}>
                      <td>{c.name}</td>
                      <td className="topbar-sub">{c.type}</td>
                      <td className="mono">{c.officer_count ?? 0}</td>
                      <td><span className={`badge ${c.status === 'Active' ? 'badge-active' : 'badge-inactive'}`}>{c.status}</span></td>
                    </tr>
                  ))}
                  {commands.length === 0 && (
                    <tr><td colSpan={4} className="empty-row">No commands recorded under this division.</td></tr>
                  )}
                </tbody>
              </table>
            </div>
          )}
        </div>
      ))}
    </div>
  )
}
