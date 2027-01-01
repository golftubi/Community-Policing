import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'

const DEPARTMENTS = ['Admin', 'Intelligence', 'Operations', 'Provost', 'Parade']

export default function ResourceAssignmentFields({ scope, value, onChange }) {
  const [commands, setCommands] = useState([])
  const [loadError, setLoadError] = useState('')

  useEffect(() => {
    let active = true
    async function load() {
      let query = supabase.from('command')
        .select('id, name, type, division_id, parent_command_id')
        .order('name')
      if (scope?.org_level === 'Division' && scope.division_id) {
        query = query.eq('division_id', scope.division_id)
      }
      const { data, error } = await query
      if (!active) return
      if (error) {
        setLoadError(error.message)
        return
      }
      let rows = data || []
      if (scope?.org_level === 'Command' && scope.command_id) {
        rows = rows.filter((c) => c.id === scope.command_id || c.parent_command_id === scope.command_id)
      }
      setCommands(rows)
    }
    load()
    return () => { active = false }
  }, [scope?.org_level, scope?.division_id, scope?.command_id])

  const department = scope?.access_scope === 'department'
    ? scope.department || ''
    : value?.department || ''
  const commandId = value?.command_id || (scope?.org_level === 'Command' ? scope.command_id || '' : '')
  const selectedCommand = commands.find((c) => c.id === commandId)

  useEffect(() => {
    if (!scope) return
    const next = {
      department: scope.access_scope === 'department' ? scope.department || '' : value?.department || '',
      command_id: commandId,
      division_id: selectedCommand?.division_id || (scope.org_level === 'Command' ? scope.division_id : value?.division_id) || '',
    }
    if (next.department !== value?.department ||
        next.command_id !== value?.command_id ||
        next.division_id !== value?.division_id) onChange(next)
  }, [scope?.access_scope, scope?.department, scope?.org_level, scope?.division_id, scope?.command_id, commandId, selectedCommand?.division_id])

  function updateCommand(id) {
    const command = commands.find((c) => c.id === id)
    onChange({
      ...value,
      department,
      command_id: id,
      division_id: command?.division_id || '',
    })
  }

  function updateDepartment(nextDepartment) {
    onChange({ ...value, department: nextDepartment, command_id: commandId, division_id: selectedCommand?.division_id || value?.division_id || '' })
  }

  return (
    <fieldset disabled={!scope || scope.access_scope === 'officer'} className="sheet-form" style={{ border: '1px solid var(--line)', borderRadius: 10, padding: 12, margin: '8px 0' }}>
      <legend>Record ownership & access scope</legend>
      {scope?.access_scope === 'full' ? (
        <label>Department
          <select required value={department} onChange={(e) => updateDepartment(e.target.value)}>
            <option value="">— select department —</option>
            {DEPARTMENTS.map((d) => <option key={d} value={d}>{d}</option>)}
          </select>
        </label>
      ) : (
        <p className="topbar-sub">Department: <strong>{department || 'Not assigned'}</strong></p>
      )}
      <label>Command
        <select required value={commandId} onChange={(e) => updateCommand(e.target.value)}>
          <option value="">— select Command —</option>
          {commands.map((c) => (
            <option key={c.id} value={c.id}>{c.name} · {c.type || 'Command'}</option>
          ))}
        </select>
      </label>
      {loadError && <p className="load-error">{loadError}</p>}
      {commands.length === 0 && !loadError && <p className="topbar-sub">No Commands are configured. Resource creation remains unavailable until the Command directory is populated.</p>}
      {scope?.access_scope === 'officer' && <p className="topbar-sub">Field-officer accounts cannot create department-managed resources.</p>}
    </fieldset>
  )
}
