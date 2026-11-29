.pragma library

var CRITICAL_URGENCY = 2

// Each history file is one line of JSON, and the reader prefixes every line
// with the file's name and a tab so an entry can be removed later. Newest
// first, by timestamp.
function parseHistory(raw) {
  var lines = String(raw || "").split("\n")
  var entries = []
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim()
    if (!line) continue
    var tab = line.indexOf("\t")
    var fileName = tab >= 0 ? line.slice(0, tab) : ""
    var json = tab >= 0 ? line.slice(tab + 1) : line
    try {
      var value = JSON.parse(json)
      if (!value || typeof value !== "object") continue
      entries.push({
        id: value.id || 0,
        fileName: fileName,
        app: value.app || "",
        summary: value.summary || "",
        body: value.body || "",
        glyph: value.glyph || "",
        critical: value.urgency === CRITICAL_URGENCY,
        timestamp: Number(value.timestamp) || 0
      })
    } catch (e) {
      continue
    }
  }
  entries.sort(function(a, b) { return b.timestamp - a.timestamp })
  return entries
}

function groupEntries(entries) {
  var groups = []
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i]
    var last = groups.length > 0 ? groups[groups.length - 1] : null
    if (last && last.app === entry.app && last.summary === entry.summary && last.body === entry.body) {
      last.fileNames.push(entry.fileName)
      last.count++
      continue
    }
    groups.push({
      app: entry.app,
      summary: entry.summary,
      body: entry.body,
      glyph: entry.glyph,
      critical: entry.critical,
      timestamp: entry.timestamp,
      fileNames: [entry.fileName],
      count: 1
    })
  }
  return groups
}

function relativeTime(timestamp, nowMs) {
  if (!(timestamp > 0)) return ""
  var seconds = Math.max(0, Math.floor((nowMs - timestamp) / 1000))
  if (seconds < 60) return "now"
  var minutes = Math.floor(seconds / 60)
  if (minutes < 60) return minutes + "m ago"
  var hours = Math.floor(minutes / 60)
  if (hours < 24) return hours + "h ago"
  var days = Math.floor(hours / 24)
  return days === 1 ? "yesterday" : days + "d ago"
}
