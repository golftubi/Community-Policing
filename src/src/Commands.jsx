import { useEffect, useMemo, useState } from 'react'
import { supabase } from './supabaseClient'

export default function Commands() {
  const [commands, setCommands] = useState([])
  const [divisionFilter, setDivisionFilter] = useState('All')
  const [search, setSearch] = useState('')
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    async function load() {
      const { data, error } = await supabase
        .from('command')
        .select('id, name, type, division_name, officer_count, status')
        .order('division_name')
        .order('name')
      if (error) {
        setLoadError(error.message)
        return
      }
      setCommands(data || [])
    }
    load()
  }, [])

  const divisionOptions = useMemo(
    () => ['All', ...Array.from(new Set(commands.map((c) => c.division_name).filter(Boolean))).sort()],
    [commands]
  )

  const filtered = useMemo(() => {
    return commands.filter((c) => {
      if (divisionFilter !== 'All' && c.division_name !== divisionFilter) return false
      if (search && !c.name.toLowerCase().includes(search.toLowerCase())) return false
      return true
    })
  }, [commands, divisionFilter, search])

  if (loadError) return <p className="load-error">Could not load commands: {loadError}</p>

  return (
    <div>
      <div className="filter-bar">
        <input
          className="filter-input"
          placeholder="Search command name…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <select className="filter-select" value={divisionFilter} onChange={(e) => setDivisionFilter(e.target.value)}>
          {divisionOptions.map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
        <span className="filter-count">{filtered.length} of {commands.length}</span>
      </div>
      <section className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Command</th>
              <th>Division</th>
              <th>Type</th>
              <th>Officers</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {filtered.map((c) => (
              <tr key={c.id}>
                <td>{c.name}</td>
                <td className="topbar-sub">{c.division_name}</td>
                <td className="topbar-sub">{c.type}</td>
                <td className="mono">{c.officer_count ?? 0}</td>
                <td><span className={`badge ${c.status === 'Active' ? 'badge-active' : 'badge-inactive'}`}>{c.status}</span></td>
              </tr>
            ))}
            {filtered.length === 0 && (
              <tr><td colSpan={5} className="empty-row">No commands match this filter.</td></tr>
            )}
          </tbody>
        </table>
      </section>
    </div>
  )
}
