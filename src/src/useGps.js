import { useCallback, useEffect, useRef, useState } from 'react'

// status: idle | locating | ok | denied | unavailable | timeout | error
// Takes the best (lowest-error) fix over ~15s, stopping early once accuracy is within 30m.
export function useGps({ auto = true } = {}) {
  const [state, setState] = useState({ status: 'idle', coords: null, error: '' })
  const watchRef = useRef(null)
  const timerRef = useRef(null)

  const stop = useCallback(() => {
    if (watchRef.current != null && 'geolocation' in navigator) navigator.geolocation.clearWatch(watchRef.current)
    watchRef.current = null
    if (timerRef.current) clearTimeout(timerRef.current)
    timerRef.current = null
  }, [])

  const request = useCallback(() => {
    if (!('geolocation' in navigator)) {
      setState({ status: 'unavailable', coords: null, error: 'This browser has no GPS support.' })
      return
    }
    stop()
    setState((s) => ({ status: 'locating', coords: s.coords, error: '' }))
    let best = null
    watchRef.current = navigator.geolocation.watchPosition(
      (pos) => {
        const c = { latitude: pos.coords.latitude, longitude: pos.coords.longitude, accuracy: pos.coords.accuracy }
        if (!best || c.accuracy < best.accuracy) {
          best = c
          setState({ status: 'ok', coords: c, error: '' })
        }
        if (c.accuracy <= 30) stop()
      },
      (err) => {
        stop()
        if (best) return
        const status = err.code === 1 ? 'denied' : err.code === 3 ? 'timeout' : 'error'
        setState({ status, coords: null, error: err.message || '' })
      },
      { enableHighAccuracy: true, timeout: 20000, maximumAge: 0 },
    )
    timerRef.current = setTimeout(stop, 15000)
  }, [stop])

  useEffect(() => {
    if (auto) request()
    return stop
  }, [auto, request, stop])

  return { ...state, request }
}
