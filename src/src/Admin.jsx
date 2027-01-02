import { useEffect, useMemo, useState } from 'react'
import { supabase } from './supabaseClient'

const TABS = ['Officer Roster', 'Users', 'Roles & Permissions', 'Commands', 'Audit Log']

// Canonical enums pulled directly from the Base44 source app's Officer/User schemas.
const RANKS = [
  'NCA · GL 02', 'NCA III · GL 03', 'NCA II · GL 04', 'NCA I · GL 05', 'SNCA · GL 06',
  'CNCA · GL 07', 'CNCA · GL 08', 'ANCS · GL 06', 'NCS · GL 07', 'HNCS · GL 08',
  'SNCS · GL 09', 'PNCS II · GL 10', 'PNCS I · GL 12', 'ACNCS · GL 13', 'CNCS · GL 14',
  'NCO II · GL 08', 'NCO I · GL 09', 'SNCO · GL 10', 'PNCO · GL 12', 'ACNCO · GL 13',
  'CNCO · GL 14', 'AC · GL 15', 'DC · GL 16', 'C · GL 17',
]

const LNSC_ROLES = [
  'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations', 'State Head - Provost', 'State Head - Parade',
  'Divisional Commander', 'Deputy Divisional Commander', 'Assistant Divisional Commander',
  'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations', 'Division HOD - Provost', 'Division HOD - Parade',
  'Parade Instructor',
  'Corps Superintendent', 'Deputy Corps Superintendent',
  'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations', 'Command HOD - Provost', 'Command HOD - Parade',
  'Command Officer', 'Assistant',
  'Field Officer - Intelligence', 'Field Officer - Operations',
]

const POLICE_ROLES = [
  'Operations', 'Intelligence', 'Provost', 'Parade', 'Patrol Officer', 'Command Officer', 'Read-only Auditor',
]

const AUTHORITY_ROWS = [
  { authority: 'Super Admin', geographic: 'Platform-wide', departments: 'All', platform: 'Yes — owner controls' },
  { authority: 'State Overwatch', geographic: 'All Lagos State', departments: 'All five departments', platform: 'No' },
  { authority: 'State Department', geographic: 'All Lagos State', departments: 'Assigned department only', platform: 'No' },
  { authority: 'Divisional Overwatch', geographic: 'One assigned Division and its Commands', departments: 'All five departments', platform: 'No' },
  { authority: 'Divisional Department', geographic: 'One assigned Division and its Commands', departments: 'Assigned department only', platform: 'No' },
  { authority: 'Command Overwatch', geographic: 'One assigned LGA/LCDA Command (LGA includes child LCDAs)', departments: 'All five departments', platform: 'No' },
  { authority: 'Command Department', geographic: 'One assigned Command', departments: 'Assigned department only', platform: 'No' },
  { authority: 'Field Officer', geographic: 'Own assigned Command', departments: 'Own department; approved field workflows only', platform: 'No' },
]

function authorityLabel(level) {
  const labels = {
    super_admin: 'Super Admin — platform owner',
    state_overwatch: 'State Overwatch',
    state_department: 'State Department',
    divisional_overwatch: 'Divisional Overwatch',
    divisional_department: 'Divisional Department',
    command_overwatch: 'Command Overwatch',
    command_department: 'Command Department',
    field_officer: 'Field Officer — restricted',
  }
  return labels[level] || 'Not assigned — access configuration incomplete'
}

function deriveAuthorityLabel(role, accessScope, orgLevel) {
  if (role === 'admin') return authorityLabel('super_admin')
  if (accessScope === 'officer') return authorityLabel('field_officer')
  if (orgLevel === 'State' && accessScope === 'full') return authorityLabel('state_overwatch')
  if (orgLevel === 'State' && accessScope === 'department') return authorityLabel('state_department')
  if (orgLevel === 'Division' && accessScope === 'full') return authorityLabel('divisional_overwatch')
  if (orgLevel === 'Division' && accessScope === 'department') return authorityLabel('divisional_department')
  if (orgLevel === 'Command' && accessScope === 'full') return authorityLabel('command_overwatch')
  if (orgLevel === 'Command' && accessScope === 'department') return authorityLabel('command_department')
  return authorityLabel(null)
}

function Shield({ on }) {
  return on ? <span className="perm-shield perm-shield-on">🛡✓</span> : <span className="perm-shield perm-shield-off">—</span>
}

function useMyScope() {
  const [scope, setScope] = useState(null)
  useEffect(() => {
    supabase.auth.getUser().then(async ({ data }) => {
      if (!data.user) return
      const { data: profile } = await supabase.from('profiles')
        .select('role, org_level, department, division_name, command_name, access_scope')
        .eq('id', data.user.id).single()
      setScope(profile)
    })
  }, [])
  return scope
}

function AddOfficerModal({ onClose, onCreated }) {
  const [form, setForm] = useState({
    rank: 'NCO II · GL 08', lnscRole: 'Field Officer - Operations', department: 'Operations',
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('officer').insert({
      rank: form.rank,
      lnsc_role: form.lnscRole,
      department: form.department,
      status: 'Active',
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
          <h2>Add Officer</h2>
          <button className="sheet-close" onClick={onClose}>✕</button>
        </div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>
            Rank
            <select value={form.rank} onChange={(e) => setForm((f) => ({ ...f, rank: e.target.value }))}>
              {RANKS.map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
          </label>
          <label>
            LNSC Role
            <select value={form.lnscRole} onChange={(e) => setForm((f) => ({ ...f, lnscRole: e.target.value }))}>
              {LNSC_ROLES.map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
          </label>
          <label>
            Department
            <select value={form.department} onChange={(e) => setForm((f) => ({ ...f, department: e.target.value }))}>
              {['Admin', 'Operations', 'Intelligence', 'Provost', 'Parade'].map((d) => <option key={d} value={d}>{d}</option>)}
            </select>
          </label>
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Adding…' : '+ Add Officer'}
          </button>
        </form>
      </div>
    </div>
  )
}

function DeployOfficerModal({ officer, onClose, onUpdated }) {
  const [divisions, setDivisions] = useState([])
  const [commands, setCommands] = useState([])
  const [form, setForm] = useState({
    orgLevel: officer.org_level || 'Command',
    divisionId: officer.division_id || '',
    commandId: officer.command_id || '',
    lnscRole: officer.lnsc_role || 'Field Officer - Operations',
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })

  useEffect(() => {
    supabase.from('division').select('id, name').order('name').then(({ data }) => setDivisions(data || []))
  }, [])

  useEffect(() => {
    if (!form.divisionId) { setCommands([]); return }
    supabase.from('command').select('id, name').eq('division_id', form.divisionId).order('name')
      .then(({ data }) => setCommands(data || []))
  }, [form.divisionId])

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const division = divisions.find((d) => d.id === form.divisionId)
    const command = commands.find((c) => c.id === form.commandId)
    const { error } = await supabase.from('officer').update({
      org_level: form.orgLevel,
      division_id: form.orgLevel === 'State' ? null : form.divisionId || null,
      division_name: form.orgLevel === 'State' ? null : division?.name || null,
      command_id: form.orgLevel === 'Command' ? form.commandId || null : null,
      command_name: form.orgLevel === 'Command' ? command?.name || null : null,
      lnsc_role: form.lnscRole,
    }).eq('id', officer.id)
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    onUpdated()
    onClose()
  }

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head">
          <h2>Deploy: {officer.rank}</h2>
          <button className="sheet-close" onClick={onClose}>✕</button>
        </div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>
            Post level
            <select value={form.orgLevel} onChange={(e) => setForm((f) => ({ ...f, orgLevel: e.target.value }))}>
              <option value="State">State</option>
              <option value="Division">Division</option>
              <option value="Command">Command</option>
            </select>
          </label>
          {form.orgLevel !== 'State' && (
            <label>
              Division
              <select value={form.divisionId} onChange={(e) => setForm((f) => ({ ...f, divisionId: e.target.value, commandId: '' }))}>
                <option value="">— select —</option>
                {divisions.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}
              </select>
            </label>
          )}
          {form.orgLevel === 'Command' && (
            <label>
              Command
              <select value={form.commandId} onChange={(e) => setForm((f) => ({ ...f, commandId: e.target.value }))}>
                <option value="">— select —</option>
                {commands.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
              </select>
            </label>
          )}
          <label>
            LNSC Role
            <select value={form.lnscRole} onChange={(e) => setForm((f) => ({ ...f, lnscRole: e.target.value }))}>
              {LNSC_ROLES.map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
          </label>
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Deploying…' : '📍 Deploy'}
          </button>
        </form>
      </div>
    </div>
  )
}

function OfficerRosterTab({ myScope }) {
  const [officers, setOfficers] = useState([])
  const [search, setSearch] = useState('')
  const [commandFilter, setCommandFilter] = useState('All Commands')
  const [deptFilter, setDeptFilter] = useState('All Departments')
  const [showAdd, setShowAdd] = useState(false)
  const [deployTarget, setDeployTarget] = useState(null)
  const [loadError, setLoadError] = useState('')

  const canManage = myScope && (myScope.role === 'admin' || myScope.org_level === 'State')

  async function load() {
    const { data, error } = await supabase
      .from('officer')
      .select('id, rank, lnsc_role, department, org_level, division_id, division_name, command_id, command_name, lga, status')
      .order('rank')
      .limit(100)
    if (error) { setLoadError(error.message); return }
    setOfficers(data || [])
  }

  useEffect(() => { load() }, [])

  async function handleRetire(officer) {
    if (!window.confirm(`Retire ${officer.rank}? This marks them inactive but keeps their record.`)) return
    const { error } = await supabase.from('officer').update({ status: 'Retired' }).eq('id', officer.id)
    if (!error) load()
  }

  const commandOptions = useMemo(() => ['All Commands', ...Array.from(new Set(officers.map((o) => o.command_name).filter(Boolean))).sort()], [officers])

  const filtered = useMemo(() => officers.filter((o) => {
    if (commandFilter !== 'All Commands' && o.command_name !== commandFilter) return false
    if (deptFilter !== 'All Departments' && o.department !== deptFilter) return false
    if (search && !o.rank.toLowerCase().includes(search.toLowerCase())) return false
    return true
  }), [officers, commandFilter, deptFilter, search])

  if (loadError) return <p className="load-error">Could not load roster: {loadError}</p>

  return (
    <div>
      <input className="sheet-search" placeholder="Search name, LNSC no, service no…" value={search} onChange={(e) => setSearch(e.target.value)} />
      <div className="filter-bar">
        <select className="filter-select" value={commandFilter} onChange={(e) => setCommandFilter(e.target.value)}>
          {commandOptions.map((c) => <option key={c} value={c}>{c}</option>)}
        </select>
        <select className="filter-select" value={deptFilter} onChange={(e) => setDeptFilter(e.target.value)}>
          <option>All Departments</option>
          {['Admin', 'Operations', 'Intelligence', 'Provost', 'Parade'].map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
      </div>
      {canManage && (
        <button className="ow-quick-btn inc-report-btn" onClick={() => setShowAdd(true)}>+ Add Officer</button>
      )}
      {!canManage && myScope && (
        <p className="topbar-sub" style={{ marginBottom: 16 }}>
          Roster management (add/transfer/deploy/remove) is handled at State level. You have read access to your own unit.
        </p>
      )}
      <div className="inc-list">
        {filtered.map((o) => (
          <div key={o.id} className="inc-card">
            <div className="inc-card-head">
              <span className="inc-card-title">{o.rank}</span>
              <span className="badge badge-active">{o.status}</span>
            </div>
            <p className="topbar-sub">{o.lnsc_role || '—'}</p>
            <p className="topbar-sub">{o.department} · {o.org_level || '—'} · {o.command_name || o.division_name || '—'}</p>
            <p className="topbar-sub">Command: {o.command_name || 'Not yet assigned'}</p>
            {canManage && (
              <div className="roster-actions">
                <button className="roster-action-btn" onClick={() => setDeployTarget(o)}>📍 Deploy</button>
                {o.status !== 'Retired' && (
                  <button className="roster-action-btn roster-action-danger" onClick={() => handleRetire(o)}>Retire</button>
                )}
              </div>
            )}
          </div>
        ))}
        {filtered.length === 0 && <p className="empty-row">No officers match this filter.</p>}
      </div>
      {showAdd && <AddOfficerModal onClose={() => setShowAdd(false)} onCreated={load} />}
      {deployTarget && (
        <DeployOfficerModal officer={deployTarget} onClose={() => setDeployTarget(null)} onUpdated={load} />
      )}
    </div>
  )
}

function EditAccessModal({ profile, onClose, onUpdated }) {
  const [divisions, setDivisions] = useState([])
  const [commands, setCommands] = useState([])
  const [form, setForm] = useState({
    role: profile.role || 'user',
    accessScope: profile.access_scope || 'department',
    department: profile.department || 'Operations',
    orgLevel: profile.access_scope === 'officer' ? 'Command' : (profile.org_level || 'Command'),
    divisionId: profile.division_id || '',
    commandId: profile.command_id || '',
    policeRole: profile.police_role || 'Operations',
    readOnly: profile.read_only || false,
  })
  const [status, setStatus] = useState({ state: 'idle', message: '' })
  const [reason, setReason] = useState('')

  useEffect(() => {
    supabase.from('division').select('id, name').order('name').then(({ data }) => setDivisions(data || []))
  }, [])

  useEffect(() => {
    if (!form.divisionId) { setCommands([]); return }
    supabase.from('command').select('id, name').eq('division_id', form.divisionId).order('name')
      .then(({ data }) => setCommands(data || []))
  }, [form.divisionId])

  async function handleSubmit(e) {
    e.preventDefault()
    if (reason.trim().length < 10) {
      setStatus({ state: 'error', message: 'Enter an access-change reason of at least 10 characters.' })
      return
    }
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.rpc('update_profile_access', {
      p_target_profile_id: profile.id,
      p_role: form.role,
      p_access_scope: form.role === 'admin' ? 'full' : form.accessScope,
      p_department: ['department', 'officer'].includes(form.accessScope) ? form.department : null,
      p_org_level: form.orgLevel,
      p_division_id: form.orgLevel === 'State' ? null : form.divisionId || null,
      p_command_id: form.orgLevel === 'Command' ? form.commandId || null : null,
      p_police_role: form.policeRole,
      p_read_only: form.readOnly,
      p_reason: reason.trim(),
    })
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    onUpdated()
    onClose()
  }

  const levelLabel = { State: 'State/HQ', Division: 'Division', Command: 'Command' }[form.orgLevel]
  const fullRoleExamples = {
    State: 'Command Center',
    Division: 'Divisional Commander / Deputy / Assistant',
    Command: 'Corps Superintendent / Deputy',
  }[form.orgLevel]
  const deptRoleExamples = {
    State: 'State Head of Department',
    Division: 'Divisional Head of Department',
    Command: 'Command Head of Department',
  }[form.orgLevel]
  const currentAuthority = deriveAuthorityLabel(form.role, form.accessScope, form.orgLevel)

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head">
          <h2>Edit Access: {profile.email}</h2>
          <button className="sheet-close" onClick={onClose}>✕</button>
        </div>
        <form onSubmit={handleSubmit} className="sheet-form">
          <label>
            Platform access role
            <select value={form.role} onChange={(e) => setForm((f) => ({ ...f, role: e.target.value }))}>
              <option value="user">user</option>
              <option value="admin">admin — Command Center (unrestricted: all divisions, all departments)</option>
            </select>
          </label>
          <label>
            Authority classification
            <input value={currentAuthority} readOnly aria-readonly="true" />
          </label>
          {form.role !== 'admin' && (
            <>
              <label>
                Posted at
                <select value={form.orgLevel} onChange={(e) => setForm((f) => ({ ...f, orgLevel: e.target.value }))}>
                  {form.accessScope === 'officer' ? (
                    <option value="Command">Command</option>
                  ) : (
                    <>
                      <option value="State">State / HQ</option>
                      <option value="Division">Division</option>
                      <option value="Command">Command</option>
                    </>
                  )}
                </select>
              </label>
              {form.orgLevel !== 'State' && (
                <label>
                  Division
                  <select value={form.divisionId} onChange={(e) => setForm((f) => ({ ...f, divisionId: e.target.value, commandId: '' }))}>
                    <option value="">— select —</option>
                    {divisions.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}
                  </select>
                </label>
              )}
              {form.orgLevel === 'Command' && (
                <label>
                  Command
                  <select value={form.commandId} onChange={(e) => setForm((f) => ({ ...f, commandId: e.target.value }))}>
                    <option value="">— select —</option>
                    {commands.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
                  </select>
                </label>
              )}
              <label>
                Access tier
                <select value={form.accessScope} onChange={(e) => setForm((f) => ({ ...f, accessScope: e.target.value, orgLevel: e.target.value === 'officer' ? 'Command' : f.orgLevel }))}>
                  <option value="full">Full {levelLabel} access — {fullRoleExamples}</option>
                  <option value="department">{levelLabel} department only — {deptRoleExamples}</option>
                  <option value="officer">Officer — report incidents and register cases only</option>
                </select>
              </label>
              {['department', 'officer'].includes(form.accessScope) && (
                <label>
                  Department
                  <select value={form.department} onChange={(e) => setForm((f) => ({ ...f, department: e.target.value }))}>
                    {['Admin', 'Operations', 'Intelligence', 'Provost', 'Parade'].map((d) => <option key={d} value={d}>{d}</option>)}
                  </select>
                </label>
              )}
            </>
          )}
          {form.role === 'admin' ? (
            <label>
              Police role
              <input value="Not applicable — platform owner" readOnly aria-readonly="true" />
            </label>
          ) : (
            <label>
              Police role (display label)
              <select value={form.policeRole} onChange={(e) => setForm((f) => ({ ...f, policeRole: e.target.value }))}>
                {POLICE_ROLES.map((r) => <option key={r} value={r}>{r}</option>)}
              </select>
            </label>
          )}
          <label>
            Reason for access change (required)
            <textarea value={reason} maxLength={500} onChange={(e) => setReason(e.target.value)} minLength={10} required placeholder="Record the authorisation and operational reason (10–500 characters)." />
          </label>
          <label className="report-checkbox">
            <input type="checkbox" checked={form.readOnly} onChange={(e) => setForm((f) => ({ ...f, readOnly: e.target.checked }))} />
            Read-only (Auditor) — can view everything their access tier allows, can never create or edit
          </label>
          {status.state === 'error' && <p className="load-error">{status.message}</p>}
          <button type="submit" className="sheet-submit" disabled={status.state === 'submitting'}>
            {status.state === 'submitting' ? 'Saving…' : 'Save access'}
          </button>
        </form>
      </div>
    </div>
  )
}

function UsersTab({ myScope }) {
  const [users, setUsers] = useState([])
  const [editTarget, setEditTarget] = useState(null)
  const [loadError, setLoadError] = useState('')

  const canManage = myScope && myScope.role === 'admin'

  async function load() {
    const { data, error } = await supabase.from('profiles')
      .select('id, email, full_name, role, police_role, authority_level, department, org_level, division_id, division_name, command_id, command_name, access_scope, read_only')
      .order('email')
    if (error) setLoadError(error.message); else setUsers(data || [])
  }

  useEffect(() => { load() }, [])

  if (loadError) return <p className="load-error">Could not load users: {loadError}</p>

  return (
    <section className="table-wrap">
      <table>
        <thead><tr><th>Email</th><th>Platform Role</th><th>Authority Tier</th><th>Police Role</th><th>Access</th><th>Posted at</th><th>Unit</th>{canManage && <th></th>}</tr></thead>
        <tbody>
          {users.map((u) => (
            <tr key={u.id}>
              <td>{u.email}</td>
              <td><span className={`badge ${u.role === 'admin' ? 'badge-active' : 'badge-inactive'}`}>{u.role}</span></td>
              <td className="topbar-sub">{authorityLabel(u.authority_level)}</td>
              <td className="topbar-sub">
                {u.authority_level === 'super_admin' ? 'Not applicable — platform owner' : (u.police_role || '—')}
                {u.read_only && <span className="badge badge-inactive" style={{ marginLeft: 6 }}>Read-only</span>}
              </td>
              <td className="topbar-sub">{u.authority_level === 'super_admin' ? 'Platform-wide control' : u.access_scope === 'full' ? 'Full unit access' : u.access_scope === 'officer' ? 'Restricted field access' : `${u.department || '—'} only`}</td>
              <td className="topbar-sub">{u.org_level || '—'}</td>
              <td className="topbar-sub">{u.command_name || u.division_name || (u.org_level === 'State' ? 'Statewide' : '—')}</td>
              {canManage && (
                <td><button className="roster-action-btn" onClick={() => setEditTarget(u)}>Edit access</button></td>
              )}
            </tr>
          ))}
          {users.length === 0 && <tr><td colSpan={canManage ? 8 : 7} className="empty-row">No user accounts yet.</td></tr>}
        </tbody>
      </table>
      {editTarget && (
        <EditAccessModal profile={editTarget} onClose={() => setEditTarget(null)} onUpdated={load} />
      )}
    </section>
  )
}

function RolesPermissionsTab() {
  return (
    <section className="table-wrap perm-table-wrap">
      <h3>Authority hierarchy and scope</h3>
      <p className="topbar-sub">Super Admin is a separate platform-owner control role. The six Overwatch tiers are derived from organisational level and access tier; field officers remain restricted operational users. Canonical departments: Admin, Intelligence, Operations, Provost and Parade.</p>
      <table>
        <thead>
          <tr><th>Authority</th><th>Geographic scope</th><th>Department coverage</th><th>Platform administration</th></tr>
        </thead>
        <tbody>
          {AUTHORITY_ROWS.map((row) => (
            <tr key={row.authority}>
              <td>{row.authority}</td><td>{row.geographic}</td><td>{row.departments}</td><td>{row.platform}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </section>
  )
}

function CommandsTab() {
  const [commands, setCommands] = useState([])
  const [search, setSearch] = useState('')
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    supabase.from('command')
      .select('id, name, code, type, division_name, parent_command_id, officer_count, status')
      .order('division_name').order('name')
      .then(({ data, error }) => { if (error) setLoadError(error.message); else setCommands(data || []) })
  }, [])

  const visibleCommands = useMemo(() => {
    const term = search.trim().toLowerCase()
    if (!term) return commands
    const matches = new Set(commands.filter((c) =>
      [c.name, c.code, c.type, c.division_name].some((v) => String(v || '').toLowerCase().includes(term))
    ).map((c) => c.id))
    commands.forEach((c) => {
      if (c.parent_command_id && matches.has(c.id)) matches.add(c.parent_command_id)
      if (c.parent_command_id && matches.has(c.parent_command_id)) matches.add(c.id)
    })
    return commands.filter((c) => matches.has(c.id))
  }, [commands, search])

  const divisions = useMemo(() => {
    const grouped = new Map()
    visibleCommands.forEach((command) => {
      const key = command.division_name || 'Division not assigned'
      if (!grouped.has(key)) grouped.set(key, [])
      grouped.get(key).push(command)
    })
    return Array.from(grouped.entries()).sort(([a], [b]) => a.localeCompare(b)).map(([name, rows]) => {
      const byId = new Map(rows.map((row) => [row.id, row]))
      const lgas = rows.filter((row) => !row.parent_command_id)
        .sort((a, b) => a.name.localeCompare(b.name))
        .map((lga) => ({
          ...lga,
          children: rows.filter((row) => row.parent_command_id === lga.id).sort((a, b) => a.name.localeCompare(b.name)),
        }))
      const unlinked = rows.filter((row) => row.parent_command_id && !byId.has(row.parent_command_id))
      return { name, rows, lgas, unlinked }
    })
  }, [visibleCommands])

  if (loadError) return <p className="load-error">Could not load Commands: {loadError}</p>

  const totalLgas = commands.filter((c) => !c.parent_command_id).length
  const totalLcdas = commands.filter((c) => !!c.parent_command_id).length

  return (
    <section className="command-directory">
      <div className="command-directory-summary">
        <div><strong>{commands.length}</strong><span>Commands</span></div>
        <div><strong>{totalLgas}</strong><span>LGA Commands</span></div>
        <div><strong>{totalLcdas}</strong><span>LCDA Commands</span></div>
        <div><strong>{divisions.length}</strong><span>Divisions shown</span></div>
      </div>
      <input
        className="sheet-search command-search"
        placeholder="Search Command, LGA or Division…"
        value={search}
        onChange={(e) => setSearch(e.target.value)}
        aria-label="Search Commands"
      />
      {divisions.map((division) => {
        const divisionLgas = division.lgas.length
        const divisionLcdas = division.rows.filter((c) => !!c.parent_command_id).length
        return (
          <section className="command-division" key={division.name}>
            <header className="command-division-head">
              <h3>{division.name} Division</h3>
              <div className="command-division-counts">
                <span>{divisionLgas} LGAs</span><span>{divisionLcdas} LCDAs</span>
              </div>
            </header>
            <div className="command-lga-list">
              {division.lgas.map((lga) => (
                <article className="command-lga-card" key={lga.id}>
                  <div className="command-lga-head">
                    <div className="command-name-wrap">
                      <strong>{lga.name}</strong>
                      <span className="command-type-label">Local Government Area</span>
                    </div>
                    <span className="command-officer-count">{lga.officer_count ?? 0} officers</span>
                  </div>
                  {lga.children.length > 0 ? (
                    <div className="command-lcda-list">
                      {lga.children.map((lcda) => (
                        <div className="command-lcda-row" key={lcda.id}>
                          <span className="command-lcda-marker" aria-hidden="true">↳</span>
                          <div className="command-name-wrap">
                            <strong>{lcda.name}</strong>
                            <span className="command-type-label">LCDA</span>
                          </div>
                          <span className="command-officer-count">{lcda.officer_count ?? 0} officers</span>
                        </div>
                      ))}
                    </div>
                  ) : <p className="command-no-child">No LCDA Commands linked</p>}
                </article>
              ))}
              {division.unlinked.map((command) => (
                <article className="command-lga-card command-unlinked" key={command.id}>
                  <strong>{command.name}</strong><span className="command-type-label">Parent LGA not loaded</span>
                </article>
              ))}
              {division.lgas.length === 0 && <p className="empty-row">No matching LGA Commands.</p>}
            </div>
          </section>
        )
      })}
      {commands.length === 0 && <p className="empty-row">No Commands are registered.</p>}
      {commands.length > 0 && visibleCommands.length === 0 && <p className="empty-row">No Commands match this search.</p>}
    </section>
  )
}

function AuditLogTab() {
  const [logs, setLogs] = useState([])
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    supabase.from('audit_log').select('id, action, actor_name, entity, details, severity, created_at')
      .order('created_at', { ascending: false }).limit(100)
      .then(({ data, error }) => { if (error) setLoadError(error.message); else setLogs(data || []) })
  }, [])

  if (loadError) return <p className="load-error">Could not load audit log: {loadError}</p>

  return (
    <section className="table-wrap">
      <table>
        <thead><tr><th>Time</th><th>Action</th><th>Actor</th><th>Entity</th><th>Severity</th></tr></thead>
        <tbody>
          {logs.map((l) => (
            <tr key={l.id}>
              <td className="mono">{new Date(l.created_at).toLocaleString()}</td>
              <td>{l.action}</td>
              <td className="topbar-sub">{l.actor_name}</td>
              <td className="topbar-sub">{l.entity || '—'}</td>
              <td><span className={`badge ${l.severity === 'Critical' ? 'badge-inactive' : 'badge-active'}`}>{l.severity}</span></td>
            </tr>
          ))}
          {logs.length === 0 && <tr><td colSpan={5} className="empty-row">No audit events recorded yet.</td></tr>}
        </tbody>
      </table>
    </section>
  )
}


function StagingProvisionerControls() {
  const candidates = [
    { id: 'ef0480fd-90c2-474e-ac2d-7e7c5faf82ec', email: 'provisioner-a@community-policing.test' },
    { id: 'fc74e164-1f46-4225-a918-c816bf0be29e', email: 'provisioner-b@community-policing.test' },
  ]
  const [ownerState, setOwnerState] = useState('checking')
  const [error, setError] = useState('')
  const [note, setNote] = useState('')
  const [submitting, setSubmitting] = useState('')
  const [appointed, setAppointed] = useState([])

  useEffect(() => {
    let active = true
    supabase.rpc('is_staging_project_security_owner').then(({ data, error: rpcError }) => {
      if (!active) return
      if (rpcError) {
        setError(rpcError.message)
        setOwnerState('error')
      } else {
        setOwnerState(data === true ? 'owner' : 'not-owner')
      }
    })
    return () => { active = false }
  }, [])

  async function appoint(candidate) {
    if (!window.confirm(`Confirm appointment of ${candidate.email} as a staging officer-identity provisioner? This is a real staging permission change. It does not affect production.`)) return
    setError('')
    setSubmitting(candidate.id)
    const { error: rpcError } = await supabase.rpc('appoint_staging_officer_identity_provisioner', {
      p_auth_user_id: candidate.id,
      p_reason_code: 'new_officer_account',
      p_reason_note: note.trim() || null,
    })
    setSubmitting('')
    if (rpcError) {
      setError(rpcError.message)
      return
    }
    setAppointed((current) => [...current, candidate.id])
    setNote('')
  }

  if (ownerState === 'checking') return <p className="topbar-sub">Checking staging project-owner authorisation…</p>
  if (ownerState === 'not-owner') return null
  if (ownerState === 'error') return <p className="load-error">Owner authorisation could not be verified: {error}</p>

  return (
    <section className="inc-card" style={{ marginTop: 18 }}>
      <div className="inc-card-head">
        <span className="inc-card-title">Staging identity provisioners</span>
        <span className="badge badge-active">Owner verified</span>
      </div>
      <p className="topbar-sub">This control is limited to the two pre-approved synthetic staging accounts. Appointment grants staging identity-provisioning authority only; it does not grant general administration or production access.</p>
      <label style={{ display: 'block', margin: '14px 0' }}>
        Appointment note (optional)
        <input value={note} maxLength={500} onChange={(e) => setNote(e.target.value)} placeholder="Reason detail, if needed" />
      </label>
      <div className="inc-list">
        {candidates.map((candidate) => (
          <div key={candidate.id} className="inc-card">
            <div className="inc-card-head"><span className="inc-card-title">{candidate.email}</span></div>
            {appointed.includes(candidate.id) ? (
              <span className="badge badge-active">Appointment submitted</span>
            ) : (
              <button className="roster-action-btn" disabled={!!submitting} onClick={() => appoint(candidate)}>
                {submitting === candidate.id ? 'Submitting…' : 'Appoint as staging provisioner'}
              </button>
            )}
          </div>
        ))}
      </div>
      {error && <p className="load-error" role="alert">{error}</p>}
      <p className="topbar-sub" style={{ marginTop: 12 }}>No account is appointed automatically. Each appointment requires your confirmation and is recorded in the protected audit log.</p>
    </section>
  )
}

export default function Admin() {
  const [tab, setTab] = useState('Officer Roster')
  const [isProjectOwner, setIsProjectOwner] = useState(false)
  const myScope = useMyScope()

  useEffect(() => {
    let active = true
    supabase.rpc('is_staging_project_security_owner').then(({ data, error }) => {
      if (!active) return
      // Fail closed: the privileged tab is available only after a positive database check.
      setIsProjectOwner(!error && data === true)
    })
    return () => { active = false }
  }, [])

  const visibleTabs = isProjectOwner ? [...TABS, 'Owner Controls'] : TABS
  useEffect(() => {
    if (!isProjectOwner && tab === 'Owner Controls') setTab('Officer Roster')
  }, [isProjectOwner, tab])

  return (
    <div className="inc-screen">
      <div className="ow-eyebrow">⚙️ ADMINISTRATION</div>
      <h1 className="ow-title">System Administration</h1>
      <p className="ow-sub">Manage users, roles, Commands, permissions and audit logs.</p>

      <div className="admin-tabs">
        {visibleTabs.map((t) => (
          <button key={t} className={`admin-tab ${tab === t ? 'admin-tab-active' : ''}`} onClick={() => setTab(t)}>
            {t}
          </button>
        ))}
      </div>

      {tab === 'Officer Roster' && <OfficerRosterTab myScope={myScope} />}
      {tab === 'Users' && <UsersTab myScope={myScope} />}
      {tab === 'Roles & Permissions' && <RolesPermissionsTab />}
      {tab === 'Commands' && <CommandsTab />}
      {tab === 'Audit Log' && <AuditLogTab />}
      {tab === 'Owner Controls' && <StagingProvisionerControls />}
    </div>
  )
}
