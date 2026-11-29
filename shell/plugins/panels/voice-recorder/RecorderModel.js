.pragma library

function emptyStatus() {
  return {
    recording: false, startedAt: 0, stoppedAt: 0, rate: 48000, channels: 1,
    source: null, sources: [],
    clean: { available: false, name: "", description: "", engine: "", active: false },
    latest: null, playing: "", playingFile: "", recordings: [], folder: ""
  }
}

function parseStatus(text) {
  try {
    var parsed = JSON.parse(String(text || "{}"))
    var status = emptyStatus()
    for (var key in parsed) if (parsed[key] !== undefined && parsed[key] !== null) status[key] = parsed[key]
    return status
  } catch (error) {
    return emptyStatus()
  }
}

function clock(seconds) {
  var total = Math.max(0, Math.floor(seconds))
  var minutes = Math.floor(total / 60)
  var rest = total % 60
  var hours = Math.floor(minutes / 60)
  var mm = String(minutes % 60).padStart(2, "0")
  var ss = String(rest).padStart(2, "0")
  return hours > 0 ? hours + ":" + mm + ":" + ss : mm + ":" + ss
}

function formatText(status) {
  return Math.round(status.rate / 1000) + " kHz  ·  " + (status.channels === 1 ? "mono" : "stereo")
}

function stateText(status) {
  if (status.recording) return "Recording"
  if (status.latest) return "Recording saved"
  return "Ready"
}

function cleanDetail(status) {
  var parts = [status.clean.engine, Math.round(status.rate / 1000) + " kHz"]
  return parts.filter(function(part) { return part }).join("  ·  ")
}

function recordingTitle(recording) {
  var date = new Date(recording.modified || 0)
  var today = new Date()
  var sameDay = date.toDateString() === today.toDateString()
  return sameDay
    ? "Today, " + Qt.formatTime(date, "hh:mm")
    : Qt.formatDateTime(date, "ddd d MMM, hh:mm")
}
