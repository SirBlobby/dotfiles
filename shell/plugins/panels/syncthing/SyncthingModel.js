.pragma library

var STATE_LABELS = {
  stopped: "Stopped",
  idle: "Up to date",
  syncing: "Syncing",
  scanning: "Scanning",
  paused: "Paused",
  error: "Needs attention"
}

var FOLDER_ICONS = {
  idle: "󰄬",
  paused: "󰏤",
  error: "󰀦"
}

function emptyStatus() {
  return { installed: true, running: false, service: false, url: "", state: "stopped", percent: 100, needBytes: 0, folders: [], devices: [], error: "" }
}

function parseStatus(text) {
  try {
    var parsed = JSON.parse(String(text || "{}"))
    var status = emptyStatus()
    for (var key in parsed) status[key] = parsed[key]
    return status
  } catch (error) {
    return emptyStatus()
  }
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

function isBusy(state) {
  return String(state).indexOf("sync") === 0 || String(state).indexOf("scan") === 0
}

function stateLabel(status) {
  if (!status.installed) return "Not installed"
  if (status.state === "syncing") return "Syncing  " + status.percent + "%"
  return STATE_LABELS[status.state] || "Up to date"
}

function folderState(folder) {
  if (folder.errors > 0) return folder.errors + (folder.errors === 1 ? " error" : " errors")
  if (folder.state === "paused") return "Paused"
  if (String(folder.state).indexOf("sync") === 0) return folder.percent + "%  ·  " + formatBytes(folder.needBytes) + " left"
  if (String(folder.state).indexOf("scan") === 0) return "Scanning"
  if (folder.state === "unknown") return "Unknown"
  return "Up to date"
}

function folderIcon(folder) {
  if (folder.errors > 0 || folder.state === "error") return FOLDER_ICONS.error
  if (isBusy(folder.state)) return "󰓦"
  return FOLDER_ICONS[folder.state] || FOLDER_ICONS.idle
}

function connectedCount(status) {
  return status.devices.filter(function(device) { return device.connected }).length
}

function summary(status) {
  if (!status.running) return status.installed ? "Turn it on to sync your folders" : "Install syncthing to sync folders between devices"
  var parts = [status.folders.length + (status.folders.length === 1 ? " folder" : " folders")]
  parts.push(connectedCount(status) + "/" + status.devices.length + " devices online")
  if (status.needBytes > 0) parts.push(formatBytes(status.needBytes) + " left")
  return parts.join("  ·  ")
}
