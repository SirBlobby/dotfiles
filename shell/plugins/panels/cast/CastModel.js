.pragma library

function emptyStatus() {
  return {
    localAddress: "", firewall: false,
    sunshine: { installed: false, running: false, streaming: false, webUrl: "" },
    chromecast: { installed: false, devices: [], mirror: {}, media: {} },
    monitors: [], shares: [], recording: false
  }
}

function parseStatus(text) {
  try {
    var parsed = JSON.parse(String(text || "{}"))
    var status = emptyStatus()
    for (var key in parsed) if (parsed[key] !== undefined && parsed[key] !== null) status[key] = parsed[key]
    return status
  } catch (error) {
    return null
  }
}

function activeSession(status) {
  if (status.chromecast.mirror && status.chromecast.mirror.active) return status.chromecast.mirror
  if (status.chromecast.media && status.chromecast.media.active) return status.chromecast.media
  return null
}

function sessionTitle(status) {
  var mirror = status.chromecast.mirror
  if (mirror && mirror.active) return "Mirroring " + mirror.monitor + " to " + mirror.deviceName
  var media = status.chromecast.media
  if (media && media.active) return "Casting " + media.title + " to " + media.deviceName
  return ""
}

function lastError(status) {
  var mirror = status.chromecast.mirror || {}
  var media = status.chromecast.media || {}
  return mirror.error || media.error || ""
}

function monitorOptions(status) {
  return status.monitors.map(function(monitor) { return { value: monitor.name, label: monitor.name } })
}

function focusedMonitor(status) {
  var focused = status.monitors.filter(function(monitor) { return monitor.focused })[0]
  return focused ? focused.name : (status.monitors[0] ? status.monitors[0].name : "")
}

function sunshineText(status) {
  var sunshine = status.sunshine
  if (!sunshine.installed) return "Install sunshine to stream to Moonlight"
  if (sunshine.streaming) return "A device is watching"
  if (sunshine.running) return "Waiting for Moonlight  ·  " + (status.localAddress || "this PC")
  return "Off"
}

function shareCount(status) {
  return status.shares.length + (status.recording ? 1 : 0)
}

function isLink(text) {
  return /^https?:\/\//.test(String(text).trim())
}
