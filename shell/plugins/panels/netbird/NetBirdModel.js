.pragma library

var STATE_LABELS = {
  Connected: "Connected",
  Connecting: "Connecting",
  Idle: "Disconnected",
  NeedsLogin: "Signed out",
  LoginFailed: "Sign-in failed",
  SessionExpired: "Session expired",
  DaemonDown: "Service not running"
}

function stateLabel(status) {
  return STATE_LABELS[status] || (status ? String(status) : "Unknown")
}

function needsLogin(status) {
  return status === "NeedsLogin" || status === "LoginFailed" || status === "SessionExpired"
}

function hostOf(url) {
  var match = String(url || "").match(/^[a-z]+:\/\/([^/:]+)/i)
  return match ? match[1] : String(url || "")
}

function shortName(fqdn) {
  var text = String(fqdn || "")
  var dot = text.indexOf(".")
  return dot > 0 ? text.slice(0, dot) : text
}

function formatLatency(nanoseconds) {
  var value = Number(nanoseconds) || 0
  if (value <= 0) return ""
  var milliseconds = value / 1000000
  return milliseconds < 10 ? milliseconds.toFixed(1) + " ms" : Math.round(milliseconds) + " ms"
}

function formatBytes(bytes) {
  var value = Number(bytes) || 0
  var units = ["B", "KB", "MB", "GB", "TB"]
  var index = 0
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024
    index++
  }
  return (index === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[index]
}

function sinceText(isoTime, nowMs) {
  var time = Date.parse(String(isoTime || ""))
  if (isNaN(time) || time <= 0 || new Date(time).getFullYear() < 2000) return ""
  var seconds = Math.max(0, Math.floor((nowMs - time) / 1000))
  if (seconds < 60) return "just now"
  if (seconds < 3600) return Math.floor(seconds / 60) + "m ago"
  if (seconds < 86400) return Math.floor(seconds / 3600) + "h ago"
  return Math.floor(seconds / 86400) + "d ago"
}

function peers(status) {
  var details = status && status.peers && status.peers.details ? status.peers.details : []
  var list = details.map(function(peer) {
    return {
      name: shortName(peer.fqdn) || peer.netbirdIp || "peer",
      fqdn: peer.fqdn || "",
      address: peer.netbirdIp || "",
      online: peer.status === "Connected",
      status: peer.status || "",
      connectionType: peer.connectionType && peer.connectionType !== "-" ? peer.connectionType : "",
      latency: formatLatency(peer.latency),
      received: Number(peer.transferReceived) || 0,
      sent: Number(peer.transferSent) || 0,
      lastSeen: peer.lastStatusUpdate || ""
    }
  })
  list.sort(function(first, second) {
    return (second.online - first.online) || first.name.localeCompare(second.name)
  })
  return list
}

function relaySummary(status) {
  var relays = status && status.relays ? status.relays : null
  if (!relays || !relays.total) return ""
  return (relays.available || 0) + " of " + relays.total + " available"
}

function recentEvents(status, count) {
  var events = status && status.events ? status.events.slice() : []
  var seen = {}
  var picked = []
  for (var i = events.length - 1; i >= 0 && picked.length < count; i--) {
    var message = events[i].userMessage || events[i].message || ""
    if (message === "" || seen[message]) continue
    seen[message] = true
    picked.push({ message: message, severity: events[i].severity || "INFO", time: events[i].timestamp || "" })
  }
  return picked
}

function networkList(status) {
  var networks = status && status.networks ? status.networks : []
  return Array.isArray(networks) ? networks : []
}
