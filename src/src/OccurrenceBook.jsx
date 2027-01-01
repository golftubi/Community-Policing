import { useEffect, useState } from 'react'
import { supabase } from './supabaseClient'

const ENTRY_TYPES = [
  'Incident Report', 'Arrest', 'Complaint', 'Statement', 'Property Deposit',
  'Property Release', 'Bail', 'Duty Handover', 'Visitor Log', 'Vehicle Movement', 'General Note',
]

function VerifyChainButton() {
  const [result, setResult] = useState(null)
  const [checking, setChecking] = useState(false)

  async function run() {
    setChecking(true)
    setResult(null)
    const { data, error } = await supabase.rpc('verify_occurrence_book_chain')
    setChecking(false)
    if (error) {
      setResult({ ok: false, message: error.message })
      return
    }
    const row = data?.[0]
    setResult(
      row?.is_valid
        ? { ok: true, message: 'Chain intact — no tampering detected.' }
        : { ok: false, message: `Chain broken at entry #${row?.first_broken_entry}.` }
    )
  }

  return (
    <div className="ob-verify">
      <button className="ob-verify-btn" onClick={run} disabled={checking}>
        {checking ? 'Verifying…' : 'Verify chain integrity'}
      </button>
      {result && (
        <span className={result.ok ? 'ob-verify-ok' : 'ob-verify-bad'}>{result.message}</span>
      )}
    </div>
  )
}

function NewEntryForm({ onCreated }) {
  const [open, setOpen] = useState(false)
  const [form, setForm] = useState({ entryType: 'General Note', officerName: '', commandId: '', narrative: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })
  const [commands, setCommands] = useState([])

  useEffect(() => {
    supabase.from('command').select('id, name, type, division_name').order('name')
      .then(({ data, error }) => {
        if (error) setStatus({ state: 'error', message: error.message })
        else setCommands(data || [])
      })
  }, [])

  async function handleSubmit(e) {
    e.preventDefault()
    setStatus({ state: 'submitting', message: '' })
    const { error } = await supabase.from('occurrence_book').insert({
      entry_type: form.entryType,
      officer_name: form.officerName,
      command_id: form.commandId,
      narrative: form.narrative,
    })
    if (error) {
      setStatus({ state: 'error', message: error.message })
      return
    }
    setForm({ entryType: 'General Note', officerName: '', commandId: '', narrative: '' })
    setStatus({ state: 'idle', message: '' })
    setOpen(false)
    onCreated()
  }

  if (!open) {
    return (
      <button className="ob-new-btn" onClick={() => setOpen(true)}>+ New entry</button>
    )
  }

  return (
    <form className="ob-form" onSubmit={handleSubmit}>
      <div className="ob-form-row">
        <label>
          Entry type
          <select value={form.entryType} onChange={(e) => setForm((f) => ({ ...f, entryType: e.target.value }))}>
            {ENTRY_TYPES.map((t) => <option key={t} value={t}>{t}</option>)}
          </select>
        </label>
        <label>
          Recording officer
          <input required value={form.officerName} onChange={(e) => setForm((f) => ({ ...f, officerName: e.target.value }))} />
        </label>
        <label>
          Command
          <select required value={form.commandId} onChange={(e) => setForm((f) => ({ ...f, commandId: e.target.value }))}>
            <option value="">— select Command —</option>
            {commands.map((c) => <option key={c.id} value={c.id}>{c.name} · {c.type || 'Command'} · {c.division_name}</option>)}
          </select>
          {commands.length === 0 && <span className="topbar-sub">No Commands are configured yet. Ledger entries remain unavailable until the Command directory is populated.</span>}
        </label>
      </div>
      <label>
        Narrative
        <textarea required rows={3} value={form.narrative} onChange={(e) => setForm((f) => ({ ...f, narrative: e.target.value }))} />
      </label>
      {status.state === 'error' && <p className="load-error">{status.message}</p>}
      <div className="ob-form-actions">
        <button type="button" className="rail-signout" onClick={() => setOpen(false)}>Cancel</button>
        <button type="submit" disabled={status.state === 'submitting'}>
          {status.state === 'submitting' ? 'Recording…' : 'Record entry'}
        </button>
      </div>
    </form>
  )
}

export default function OccurrenceBook() {
  const [entries, setEntries] = useState([])
  const [loadError, setLoadError] = useState('')

  async function load() {
    const { data, error } = await supabase
      .from('occurrence_book')
      .select('id, entry_number, entry_type, officer_name, command_name, narrative, occurred_at, entry_hash')
      .order('entry_number', { ascending: false })
      .limit(100)
    if (error) {
      setLoadError(error.message)
      return
    }
    setEntries(data || [])
  }

  useEffect(() => {
    load()
  }, [])

  if (loadError) return <p className="load-error">Could not load the occurrence book: {loadError}</p>

  return (
    <div>
      <div className="ob-toolbar">
        <NewEntryForm onCreated={load} />
        <VerifyChainButton />
      </div>
      <div className="ob-ledger">
        {entries.map((e) => (
          <div key={e.id} className="ob-entry">
            <div className="ob-entry-header">
              <span className="mono">#{e.entry_number}</span>
              <span className="ob-entry-type">{e.entry_type}</span>
              <span className="topbar-sub">{e.officer_name}{e.command_name ? ` · ${e.command_name}` : ''}</span>
              <span className="ob-entry-time mono">{new Date(e.occurred_at).toLocaleString()}</span>
            </div>
            <p className="ob-entry-narrative">{e.narrative}</p>
            <span className="ob-entry-hash mono">{e.entry_hash.slice(0, 16)}…</span>
          </div>
        ))}
        {entries.length === 0 && <p className="empty-row">No occurrence book entries yet.</p>}
      </div>
    </div>
  )
}
