.pragma library

var MODE_OPTIONS = [
  { value: "noise-cancelling", label: "NC" },
  { value: "wind", label: "Wind" },
  { value: "ambient", label: "Ambient" },
  { value: "off", label: "Off" }
]

var MODE_NAMES = {
  "noise-cancelling": "Noise cancelling",
  "wind": "Wind reduction",
  "ambient": "Ambient sound",
  "off": "Off"
}

var EQUALIZER_OPTIONS = [
  { value: "off", label: "Off" },
  { value: "bright", label: "Bright" },
  { value: "excited", label: "Excited" },
  { value: "mellow", label: "Mellow" },
  { value: "relaxed", label: "Relaxed" },
  { value: "vocal", label: "Vocal" },
  { value: "treble-boost", label: "Treble boost" },
  { value: "bass-boost", label: "Bass boost" },
  { value: "speech", label: "Speech" },
  { value: "manual", label: "Manual" },
  { value: "custom-1", label: "Custom 1" },
  { value: "custom-2", label: "Custom 2" }
]

var POWER_OFF_OPTIONS = [
  { value: "never", label: "Never" },
  { value: "when-taken-off", label: "When taken off" }
]

var LOGGING_ORDER = ["errors", "all", "off"]
var LOGGING_NAMES = { errors: "only error logging", all: "verbose logging", off: "logging off" }

function emptyState() {
  return { daemon: false, connected: false, session: "disconnected", name: "", battery: null, mode: "", holdSession: true, logging: "errors", error: "" }
}

function parseState(line) {
  try {
    var parsed = JSON.parse(String(line || "{}"))
    var state = emptyState()
    for (var key in parsed) state[key] = parsed[key]
    return state
  } catch (error) {
    return null
  }
}

function headerMeta(state) {
  var parts = []
  if (state.connected && state.mode) parts.push(MODE_NAMES[state.mode] || state.mode)
  else if (!state.daemon) parts.push("Daemon not running")
  else if (state.session === "released") parts.push("Session released")
  else if (state.session === "connecting") parts.push("Connecting")
  else if (!state.name) parts.push("Not connected")
  else parts.push("Waiting for control session")
  if (typeof state.battery === "number") parts.push(state.battery + "%" + (state.charging ? " charging" : ""))
  return parts.join("  ·  ")
}

function footerText(state) {
  var parts = []
  if (state.codec) parts.push(state.codec)
  if (state.firmware) parts.push("firmware " + state.firmware)
  parts.push(LOGGING_NAMES[state.logging] || "only error logging")
  return parts.join("  ·  ")
}

function nextLogging(current) {
  var index = LOGGING_ORDER.indexOf(current)
  return LOGGING_ORDER[(index + 1) % LOGGING_ORDER.length]
}
