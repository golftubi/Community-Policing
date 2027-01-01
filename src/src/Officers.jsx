import { useEffect, useMemo, useState } from 'react'
import { supabase } from './supabaseClient'

const PAGE_SIZE = 50

export default function Officers() {
  const [officers, setOfficers] = useState([])
  const [total, setTotal] = useState(0)
  const [page, setPage] = useState(0)
  const [department, setDepartment] = useState('All')
  const [divisionFilter, setDivisionFilter] = useState('All')
  const [search, setSearch] = useState('')
  const [divisions, setDivisions] = useState([])
  const [loadError, setLoadError] = useState('')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    supabase.from('division').select('name').order('name').then(({ data }) => {
      setDivisions((data || []).map((d) => d.name))
    })
  }, [])

  useEffect(() => {
    setPage(0)
  }, [department, divisionFilter, search])

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      let query = supabase
        .from('officer')
        .select('id, rank, department, division_name, command_name, lga, status, org_level', { count: 'exact' })

      if (department !== 'All') query = query.eq('department', department)
      if (divisionFilter !== 'All') query = query.eq('division_name', divisionFilter)
      if (search) query = query.or(`rank.ilike.%${search}%,command_name.ilike.%${search}%,lga.ilike.%${search}%`)

      const from = page * PAGE_SIZE
      const { data, error, count } = await query.order('rank').range(from, from + PAGE_SIZE - 1)
      if (cancelled) return
      setLoading(false)
      if (error) {
        setLoadError(error.message)
        return
      }
      setOfficers(data || [])
      setTotal(count || 0)
    }
    load()
    return () => { cancelled = true }
  }, [department, divisionFilter, search, page])

  const pageCount = Math.max(1, Math.ceil(total / PAGE_SIZE))

  if (loadError) return <p className="load-error">Could not load officers: {loadError}</p>

  return (
    <div>
      <div className="filter-bar">
        <input
          className="filter-input"
          placeholder="Search rank, command, LGA…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <select className="filter-select" value={department} onChange={(e) => setDepartment(e.target.value)}>
          {['All', 'Admin', 'Intelligence', 'Operations', 'Provost', 'Parade'].map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
        <select className="filter-select" value={divisionFilter} onChange={(e) => setDivisionFilter(e.target.value)}>
          <option value="All">All divisions</option>
          {divisions.map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
        <span className="filter-count">{total} officers</span>
      </div>
      <section className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Rank</th>
              <th>Department</th>
              <th>Division</th>
              <th>Command</th>
              <th>LGA</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {officers.map((o) => (
              <tr key={o.id}>
                <td>{o.rank}</td>
                <td className="topbar-sub">{o.department}</td>
                <td className="topbar-sub">{o.division_name || '—'}</td>
                <td className="topbar-sub">{o.command_name || '—'}</td>
                <td className="topbar-sub">{o.lga || '—'}</td>
                <td><span className={`badge ${o.status === 'Active' ? 'badge-active' : 'badge-inactive'}`}>{o.status}</span></td>
              </tr>
            ))}
            {!loading && officers.length === 0 && (
              <tr><td colSpan={6} className="empty-row">No officers match this filter.</td></tr>
            )}
          </tbody>
        </table>
      </section>
      <div className="pager">
        <button disabled={page === 0} onClick={() => setPage((p) => p - 1)}>← Previous</button>
        <span className="topbar-sub">Page {page + 1} of {pageCount}</span>
        <button disabled={page + 1 >= pageCount} onClick={() => setPage((p) => p + 1)}>Next →</button>
      </div>
    </div>
  )
}
