import { useEffect, useState } from 'react'
import { canPromptInstall, promptInstall, platformInfo } from './push'

export default function InstallGuide({ onClose }) {
  const info = platformInfo()
  const [canInstall, setCanInstall] = useState(canPromptInstall())

  useEffect(() => {
    const on = () => setCanInstall(true)
    window.addEventListener('cp-install-available', on)
    return () => window.removeEventListener('cp-install-available', on)
  }, [])

  return (
    <div className="sheet-overlay" onClick={onClose}>
      <div className="sheet-modal guide-modal" onClick={(e) => e.stopPropagation()}>
        <div className="sheet-modal-head">
          <h2>Install &amp; get push alerts</h2>
          <button className="sheet-close" onClick={onClose}>✕</button>
        </div>

        <section className={`guide-section ${info.android ? 'guide-current' : ''}`}>
          <h3>🤖 Android (Chrome)</h3>
          <ol>
            <li>Open this app's link in <strong>Chrome</strong>.</li>
            <li>Tap <strong>⋮</strong> → <strong>Install app</strong> (or <em>Add to Home screen</em>).
              {canInstall && <> <button className="guide-btn" onClick={async () => { await promptInstall(); setCanInstall(false) }}>Install now</button></>}
            </li>
            <li>Open <strong>Community Policing</strong> from your home screen and sign in.</li>
            <li>Tap the 🔔 bell → <strong>Enable push alerts</strong> → <strong>Allow</strong>.</li>
            <li>Tap <strong>Send test alert</strong>. It should arrive within seconds, even if you close the app.</li>
          </ol>
          <p className="guide-note">If alerts are late on Xiaomi, Oppo, Vivo, Tecno or Infinix phones: Settings → Apps → Chrome → Battery → <strong>Unrestricted</strong>, and allow auto-start.</p>
        </section>

        <section className={`guide-section ${info.ios ? 'guide-current' : ''}`}>
          <h3>🍎 iPhone (iOS 16.4 or later)</h3>
          <ol>
            <li>Check your version: Settings → General → About → <strong>iOS Version 16.4+</strong>.</li>
            <li>Open this app's link in <strong>Safari</strong> (not inside WhatsApp, Facebook or another app).</li>
            <li>Tap <strong>Share</strong> (square with arrow) → <strong>Add to Home Screen</strong> → <strong>Add</strong>.</li>
            <li>Close Safari. Open <strong>Community Policing from the Home Screen icon</strong> and sign in.</li>
            <li>Tap the 🔔 bell → <strong>Enable push alerts</strong> → <strong>Allow</strong>.</li>
            <li>Tap <strong>Send test alert</strong>.</li>
          </ol>
          <p className="guide-note">On iPhone, push works <strong>only</strong> from the Home Screen app, never from a Safari tab. Also check Settings → Notifications → Community Policing is on, and that Focus / Do Not Disturb isn't silencing it.</p>
        </section>

        <p className="guide-note">Alerts on the lock screen are intentionally generic. Sign in to see the full details.</p>
      </div>
    </div>
  )
}
