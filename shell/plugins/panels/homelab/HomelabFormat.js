.pragma library

function bytes(value) {
  var size = Number(value) || 0
  var units = ["B", "KB", "MB", "GB", "TB", "PB"]
  var index = 0
  while (size >= 1024 && index < units.length - 1) {
    size /= 1024
    index++
  }
  return (index === 0 ? Math.round(size) : size.toFixed(size >= 100 ? 0 : 1)) + " " + units[index]
}

function speed(value) {
  return bytes(value) + "/s"
}

function eta(seconds) {
  if (seconds === undefined || seconds < 0) return "∞"
  var hours = Math.floor(seconds / 3600)
  var minutes = Math.floor((seconds % 3600) / 60)
  if (hours >= 24) return Math.floor(hours / 24) + "d " + (hours % 24) + "h"
  if (hours > 0) return hours + "h " + minutes + "m"
  if (minutes > 0) return minutes + "m"
  return Math.max(0, Math.round(seconds)) + "s"
}

function count(value) {
  return Number(value || 0).toLocaleString(Qt.locale(), "f", 0)
}

function ago(epochSeconds) {
  if (!epochSeconds) return ""
  var seconds = Math.max(0, Date.now() / 1000 - epochSeconds)
  if (seconds < 3600) return Math.max(1, Math.round(seconds / 60)) + "m ago"
  if (seconds < 86400) return Math.round(seconds / 3600) + "h ago"
  return Math.round(seconds / 86400) + "d ago"
}

function jobName(name) {
  var spaced = String(name).replace(/([a-z])([A-Z])/g, "$1 $2")
  return spaced.charAt(0).toUpperCase() + spaced.slice(1).toLowerCase()
}

var SERVICE_INFO = {
  plex: { title: "Plex", icon: "󰚺", secretLabel: "Plex token", secretHint: "In Plex Web open any item, choose Get Info, View XML, and copy the X-Plex-Token value from the address.", needsUser: false },
  immich: { title: "Immich", icon: "", secretLabel: "API key", secretHint: "In Immich open Account Settings, API Keys, and create a key. An admin key also shows server stats and jobs.", needsUser: false },
  qbittorrent: { title: "qBittorrent", icon: "", secretLabel: "Password", secretHint: "The Web UI username and password from qBittorrent's Web UI settings. Leave them empty if it skips login for your network.", needsUser: true }
}
