import { useCallback, useEffect, useRef, useState } from 'react'

const INCIDENT_TYPES = [
  'Robbery', 'Assault', 'Burglary', 'Homicide', 'Traffic Accident',
  'Kidnapping', 'Cybercrime', 'Public Disturbance', 'Drug Offense',
  'Firearm Incident', 'Missing Person', 'Other',
]

function makeId() {
  return crypto.randomUUID()
}

function useGps() {
  const [gps, setGps] = useState({ status: 'idle', coords: null, error: '' })
  const watchRef = useRef(null)
  const timeoutRef = useRef(null)
  const bestRef = useRef(null)

  const stop = useCallback(() => {
    if (watchRef.current !== null && 'geolocation' in navigator) {
      navigator.geolocation.clearWatch(watchRef.current)
    }
    watchRef.current = null
    if (timeoutRef.current !== null) clearTimeout(timeoutRef.current)
    timeoutRef.current = null
  }, [])

  const request = useCallback(() => {
    if (!('geolocation' in navigator)) {
      setGps({ status: 'unavailable', coords: null, error: 'This browser does not support location sharing.' })
      return
    }
    stop()
    bestRef.current = null
    setGps({ status: 'locating', coords: null, error: '' })
    watchRef.current = navigator.geolocation.watchPosition(
      (position) => {
        const coords = {
          latitude: position.coords.latitude,
          longitude: position.coords.longitude,
          accuracy: position.coords.accuracy,
          capturedAt: new Date(position.timestamp || Date.now()).toISOString(),
        }
        if (!bestRef.current || coords.accuracy < bestRef.current.accuracy) {
          bestRef.current = coords
          setGps({ status: 'ok', coords, error: '' })
        }
        if (coords.accuracy <= 30) stop()
      },
      (error) => {
        stop()
        if (bestRef.current) {
          setGps({ status: 'ok', coords: bestRef.current, error: '' })
          return
        }
        const status = error.code === 1 ? 'denied' : error.code === 3 ? 'timeout' : 'error'
        setGps({ status, coords: null, error: error.message || 'Location could not be obtained.' })
      },
      { enableHighAccuracy: true, timeout: 20000, maximumAge: 0 },
    )
    timeoutRef.current = setTimeout(() => {
      const best = bestRef.current
      stop()
      if (best) setGps({ status: 'ok', coords: best, error: '' })
      else setGps({ status: 'timeout', coords: null, error: 'No GPS fix was obtained in time.' })
    }, 15000)
  }, [stop])

  useEffect(() => {
    request()
    return stop
  }, [request, stop])

  return { ...gps, request }
}

function GpsStatus({ gps }) {
  if (gps.coords) {
    const good = gps.coords.accuracy <= 100
    return (
      <div className={`gps-status ${good ? 'gps-good' : 'gps-warn'}`}>
        <div className="gps-icon">📍</div>
        <div className="gps-copy">
          <strong>{gps.status === 'locating' ? 'Refining GPS location…' : 'GPS location captured'} · ±{Math.round(gps.coords.accuracy)} m</strong>
          <span>{gps.coords.latitude.toFixed(6)}, {gps.coords.longitude.toFixed(6)}</span>
          <small>{good ? 'Coordinates and accuracy will accompany your report.' : 'GPS accuracy is low. Move to an open area and refresh if possible.'}</small>
        </div>
        <button type="button" className="quiet-button" onClick={gps.request}>Refresh</button>
      </div>
    )
  }

  const messages = {
    locating: 'Requesting your device location. Please allow location access.',
    denied: 'Location permission was denied. You can still report using the written address.',
    unavailable: 'This browser does not support GPS. You can still report using the written address.',
    timeout: 'GPS did not return a fix in time. Retry or continue with the written address.',
    error: gps.error || 'GPS could not be read. You can still report using the written address.',
    idle: 'GPS has not been requested yet.',
  }

  return (
    <div className="gps-status gps-warn">
      <div className="gps-icon">🛰️</div>
      <div className="gps-copy">
        <strong>{gps.status === 'locating' ? 'Getting your location…' : 'GPS not captured'}</strong>
        <span>{messages[gps.status] || messages.error}</span>
      </div>
      <button type="button" className="quiet-button" onClick={gps.request}>Try GPS</button>
    </div>
  )
}

export default function App() {
  const gps = useGps()
  const [form, setForm] = useState({
    phone: '', name: '', anonymous: false, category: 'Other',
    description: '', address: '', lga: '', consent: false,
  })
  const [submissionKey, setSubmissionKey] = useState(makeId)
  const [state, setState] = useState('idle')
  const [error, setError] = useState('')
  const [receipt, setReceipt] = useState(null)

  function update(field, value) {
    setForm((current) => ({ ...current, [field]: value }))
  }

  async function submit(event) {
    event.preventDefault()
    setError('')
    setState('submitting')
    const endpoint = import.meta.env.VITE_CITIZEN_REPORT_ENDPOINT
    if (!endpoint) {
      setError('The staging reporting endpoint has not been configured.')
      setState('error')
      return
    }

    const payload = {
      idempotency_key: submissionKey,
      phone: form.phone,
      display_name: form.anonymous ? null : form.name,
      anonymous: form.anonymous,
      category: form.category,
      description: form.description,
      written_address: form.address,
      lga: form.lga,
      latitude: gps.coords?.latitude ?? null,
      longitude: gps.coords?.longitude ?? null,
      gps_accuracy_m: gps.coords?.accuracy ?? null,
      gps_captured_at: gps.coords?.capturedAt ?? null,
    }

    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      })
      const result = await response.json().catch(() => ({}))
      if (!response.ok || result.status !== 'received') {
        throw new Error(result.error || result.message || 'The report could not be received. Please try again.')
      }
      setReceipt(result)
      setState('done')
    } catch (err) {
      setError(err.message || 'Network error. Please try again.')
      setState('error')
    }
  }

  function newReport() {
    setForm({
      phone: '', name: '', anonymous: false, category: 'Other',
      description: '', address: '', lga: '', consent: false,
    })
    setSubmissionKey(makeId())
    setReceipt(null)
    setError('')
    setState('idle')
    gps.request()
  }

  if (state === 'done' && receipt) {
    const gpsMatched = receipt.routing_status === 'gps_boundary_candidate'
    return (
      <div className="page-shell">
        <div className="test-banner"><strong>STAGING TEST ENVIRONMENT — NOT AN OFFICIAL REPORTING CHANNEL.</strong> Use synthetic test details only. Do not submit real names, phone numbers or real incidents.</div>
        <main className="success-card">
          <div className="success-mark">✓</div>
          <p className="eyebrow">REPORT RECEIVED</p>
          <h1>Thank you for reporting.</h1>
          <p>Your report has entered the State Overwatch review queue. It will not be dispatched to a Command until its location is confirmed.</p>
          <div className="reference-box">
            <span>REPORT REFERENCE</span>
            <strong>{receipt.reference}</strong>
          </div>
          <div className="routing-note">
            <strong>{receipt.gps_captured ? 'GPS coordinates received' : 'GPS not available'}</strong>
            <p>{gpsMatched
              ? 'A validated boundary produced a provisional Command match. State Overwatch must confirm it.'
              : receipt.gps_captured
                ? 'Your GPS coordinates and accuracy were preserved. No validated Command polygon matched this location yet, so State Overwatch will review it.'
                : 'Your written address was preserved. State Overwatch will confirm the correct Division and Command.'}</p>
          </div>
          <button className="primary-button" onClick={newReport}>Submit another test report</button>
          <p className="small-note">Your phone number and any non-anonymous name remain in the restricted review queue. They are not copied into the Command incident record by this interim workflow.</p>
        </main>
      </div>
    )
  }

  return (
    <div className="page-shell">
      <div className="test-banner"><strong>STAGING TEST ENVIRONMENT — NOT AN OFFICIAL REPORTING CHANNEL.</strong> Use synthetic test details only. Do not submit real names, phone numbers or real incidents. For an actual emergency, contact official emergency services directly.</div>
      <header className="hero">
        <div className="brand-mark">CP</div>
        <p className="eyebrow">COMMUNITY POLICING</p>
        <h1>Report a concern.</h1>
        <p className="hero-copy">See something that needs attention? Share what happened and where it happened. Your GPS location helps identify the correct area for review.</p>
      </header>

      <main className="form-card">
        <div className="section-heading">
          <div>
            <p className="eyebrow">CITIZEN REPORTING</p>
            <h2>Report an incident</h2>
          </div>
          <span className="required-note">* Required</span>
        </div>

        <div className="gps-explainer">
          <strong>GPS is the primary location signal.</strong>
          <span>We capture your coordinates and accuracy where available. Until all Command boundaries are validated, State Overwatch confirms the destination before operational dispatch.</span>
        </div>
        <GpsStatus gps={gps} />

        <form onSubmit={submit} className="report-form">
          <label>
            Phone number <span>*</span>
            <input required type="tel" autoComplete="tel" maxLength={32} placeholder="+234 800 000 0000" value={form.phone} onChange={(e) => update('phone', e.target.value)} />
            <small>A contact number is required for this staging test. It remains in the restricted review queue.</small>
          </label>

          <label className="check-row">
            <input type="checkbox" checked={form.anonymous} onChange={(e) => update('anonymous', e.target.checked)} />
            <span>Report anonymously (your name will not be attached)</span>
          </label>

          {!form.anonymous && (
            <label>
              Your name
              <input type="text" maxLength={150} autoComplete="name" placeholder="Optional" value={form.name} onChange={(e) => update('name', e.target.value)} />
            </label>
          )}

          <label>
            Incident type <span>*</span>
            <select required value={form.category} onChange={(e) => update('category', e.target.value)}>
              {INCIDENT_TYPES.map((type) => <option key={type} value={type}>{type}</option>)}
            </select>
          </label>

          <label>
            What happened? <span>*</span>
            <textarea required minLength={10} maxLength={5000} rows={5} placeholder="Describe what you saw or experienced. Avoid guessing or including unnecessary personal details." value={form.description} onChange={(e) => update('description', e.target.value)} />
          </label>

          <label>
            Written address / landmark <span>*</span>
            <input required minLength={5} maxLength={500} placeholder="Street, junction, bus stop or landmark" value={form.address} onChange={(e) => update('address', e.target.value)} />
          </label>

          <label>
            LGA / LCDA (if known)
            <input maxLength={120} placeholder="e.g. Ikeja, Eti-Osa East, Ikorodu" value={form.lga} onChange={(e) => update('lga', e.target.value)} />
          </label>

          <label className="check-row consent-row">
            <input type="checkbox" required checked={form.consent} onChange={(e) => update('consent', e.target.checked)} />
            <span>I understand this is a staging test and I will submit synthetic information only.</span>
          </label>

          {error && <div className="error-box" role="alert">{error}</div>}
          <button className="primary-button" type="submit" disabled={state === 'submitting'}>
            {state === 'submitting' ? 'Submitting securely…' : 'Submit test report'}
          </button>
          <p className="privacy-note">Location is used to identify a provisional Division / Command match. If GPS is missing or no validated boundary matches, the report is held for State Overwatch review rather than being sent to an unverified Command.</p>
        </form>
      </main>
      <footer>Community Policing · Citizen Portal · Staging QA</footer>
    </div>
  )
}