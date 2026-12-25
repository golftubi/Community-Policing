import { useEffect, useMemo, useState } from 'react'
import { MapContainer, TileLayer, Marker, Popup } from 'react-leaflet'
import { supabase } from './supabaseClient'
import 'leaflet/dist/leaflet.css'
import L from 'leaflet'

// Default Leaflet marker icons reference bundled images that don't resolve under Vite;
// point them at a CDN instead so pins actually render.
delete L.Icon.Default.prototype._getIconUrl
L.Icon.Default.mergeOptions({
  iconRetinaUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-icon-2x.png',
  iconUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-icon.png',
  shadowUrl: 'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/images/marker-shadow.png',
})

const LAGOS_CENTER = [6.5244, 3.3792]

const PRIORITY_COLOR = { Low: '#4C9484', Medium: '#E2A33E', High: '#D9772F', Critical: '#C1483C' }

const ACTIVE_STATUSES = ['Reported', 'Under Investigation', 'Dispatched']

export default function Dispatch() {
  const [incidents, setIncidents] = useState([])
  const [vehicles, setVehicles] = useState([])
  const [officers, setOfficers] = useState([])
  const [selectedId, setSelectedId] = useState(null)
  const [form, setForm] = useState({ vehicleId: '', officerId: '', notes: '' })
  const [status, setStatus] = useState({ state: 'idle', message: '' })
  const [loadError, setLoadError] = useState('')

  async function loadAll() {
    const [incRes, vehRes, offRes] = await Promise.all([
      supabase.from('incident').select('*').in('status', ACTIVE_STATUSES).order('created_at', { ascending: false }),
      supabase.from('vehicle').select('id, registration, type, status').eq('status', 'Available'),
      supabase.from('officer').select('id, rank, department, division_name, command_name, lga')
        .eq('department', 'Operations').order('rank').limit(200),
    ])
    const firstError = [incRes, vehRes, offRes].find((r) => r.error)?.error
    if (firstError) {
      setLoadError(firstError.message)
      return
    }
    setIncidents(incRes.data || [])
    setVehicles(vehRes.data || [])
    setOfficers(offRes.data || [])
  }

  useEffect(() => {
    loadAll()
  }, [])

  const selected = useMemo(() => incidents.find((i) => i.id === selectedId) || null, [incidents, selectedId])
  const mappable = useMemo(() => incidents.filter((i) => i.latitude), [incidents])

  async function handleDispatch(e) {
    e.preventDefault()
    if (!selected) return
    setStatus({ state: 'submitting', message: '' })

    const officer = officers.find((o) => o.id === form.officerId)
    const vehicle = vehicles.find((v) => v.id === form.vehicleId)

    const { error: paError } = await supabase.from('patrol_assignment').insert({
      incident_id: selected.id,
      incident_title: selected.title,
      vehicle_id: form.vehicleId || null,
      vehicle_registration: vehicle?.registration || null,
      lead_officer_id: form.officerId || null,
      lead_officer_name: officer ? `${officer.rank} · ${officer.command_name || officer.division_name || officer.lga || ''}`.trim() : 'Unassigned',
      status: 'Dispatched',
      priority: selected.priority,
      dispatch_location: selected.location,
      notes: form.notes || null,
      dispatched_at: new Date().toISOString(),
    })

    if (paError) {
      setStatus({ state: 'error', message: paError.message })
      return
    }

    const updates = [
      supabase.from('incident').update({ status: 'Dispatched', assigned_officer_id: form.officerId || null, assigned_officer_name: officer ? `${officer.rank}` : null }).eq('id', selected.id),
    ]
    if (form.vehicleId) {
      updates.push(supabase.from('vehicle').update({ status: 'On Patrol' }).eq('id', form.vehicleId))
    }
    await Promise.all(updates)

    setStatus({ state: 'done', message: 'Dispatched.' })
    setForm({ vehicleId: '', officerId: '', notes: '' })
    setSelectedId(null)
    loadAll()
  }

  return (
    <div className="dispatch-layout">
      <section className="dispatch-queue">
        <h2>Active incidents ({incidents.length})</h2>
        {loadError && <p className="load-error">Could not load: {loadError}</p>}
        <div className="queue-list">
          {incidents.map((i) => (
            <button
              key={i.id}
              className={`queue-item ${selectedId === i.id ? 'queue-item-active' : ''}`}
              onClick={() => setSelectedId(i.id)}
            >
              <span className="queue-priority" style={{ background: PRIORITY_COLOR[i.priority] || '#94A2B8' }} />
              <span className="queue-body">
                <span className="queue-title">{i.title}</span>
                <span className="queue-meta">{i.type} · {i.location} · {i.status}</span>
              </span>
            </button>
          ))}
          {incidents.length === 0 && !loadError && <p className="empty-row">No active incidents right now.</p>}
        </div>
      </section>

      <section className="dispatch-map">
        <MapContainer center={LAGOS_CENTER} zoom={11} style={{ height: '100%', width: '100%' }}>
          <TileLayer
            attribution='&copy; OpenStreetMap contributors'
            url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
          />
          {mappable.map((i) => (
            <Marker key={i.id} position={[i.latitude, i.longitude || 3.3792]}>
              <Popup>
                <strong>{i.title}</strong><br />
                {i.type} · {i.priority}<br />
                {i.location}
              </Popup>
            </Marker>
          ))}
        </MapContainer>
      </section>

      {selected && (
        <section className="dispatch-panel">
          <h3>Dispatch: {selected.title}</h3>
          <p className="topbar-sub">{selected.description}</p>
          <form onSubmit={handleDispatch} className="dispatch-form">
            <label>
              Vehicle
              <select value={form.vehicleId} onChange={(e) => setForm((f) => ({ ...f, vehicleId: e.target.value }))}>
                <option value="">— none available / not needed —</option>
                {vehicles.map((v) => <option key={v.id} value={v.id}>{v.registration} · {v.type}</option>)}
              </select>
            </label>
            <label>
              Lead officer
              <select required value={form.officerId} onChange={(e) => setForm((f) => ({ ...f, officerId: e.target.value }))}>
                <option value="">— select —</option>
                {officers.map((o) => (
                  <option key={o.id} value={o.id}>
                    {o.rank} · {o.command_name || o.division_name || o.lga || 'Unassigned'}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Notes
              <textarea rows={2} value={form.notes} onChange={(e) => setForm((f) => ({ ...f, notes: e.target.value }))} />
            </label>
            {status.state === 'error' && <p className="cp-error">{status.message}</p>}
            <div className="dispatch-actions">
              <button type="button" className="rail-signout" onClick={() => setSelectedId(null)}>Cancel</button>
              <button type="submit" disabled={status.state === 'submitting'}>
                {status.state === 'submitting' ? 'Dispatching…' : 'Dispatch'}
              </button>
            </div>
          </form>
        </section>
      )}
    </div>
  )
}
