.pragma library

var EFFECT_LABELS = {
  static: "Static",
  spectrum: "Spectrum",
  wave: "Wave",
  breath: "Breath",
  reactive: "Reactive",
  starlight: "Starlight",
  ripple: "Ripple",
  none: "Off"
}

var CARD_EFFECTS = ["static", "spectrum", "wave", "breath"]
var COLOUR_EFFECTS = ["static", "breath", "reactive", "starlight", "ripple"]
var RANDOM_EFFECTS = ["breath", "starlight", "ripple"]
var SPEED_EFFECTS = ["reactive", "starlight"]

var SPEED_OPTIONS = [
  { value: "fast", label: "Fast" },
  { value: "normal", label: "Normal" },
  { value: "slow", label: "Slow" }
]

var DIRECTION_OPTIONS = [
  { value: "left", label: "  Left" },
  { value: "right", label: "Right  " }
]

var SWATCHES = ["#ff0000", "#ff6a00", "#ffd000", "#00ff00", "#00ffff", "#0040ff", "#8000ff", "#ff00aa", "#ffffff"]

function emptyStatus() {
  return {
    available: true, error: "", devices: [], present: false, serial: "", name: "", type: "",
    firmware: "", layout: "", brightness: null, effect: "", random: false, colour: "#00ff00",
    speed: "normal", direction: "right", effects: [], gameMode: null, lightsOn: false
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

function effectOptions(status, only) {
  return status.effects
    .filter(function(effect) { return !only || only.indexOf(effect) !== -1 })
    .map(function(effect) { return { value: effect, label: EFFECT_LABELS[effect] || effect } })
}

function usesColour(status) {
  return COLOUR_EFFECTS.indexOf(status.effect) !== -1 && !status.random
}

function canRandom(status) {
  return RANDOM_EFFECTS.indexOf(status.effect) !== -1
}

function hasSpeed(status) {
  return SPEED_EFFECTS.indexOf(status.effect) !== -1
}

function metaText(status) {
  var parts = []
  if (status.firmware) parts.push("Firmware " + status.firmware)
  if (status.layout) parts.push(status.layout)
  if (status.serial) parts.push(status.serial)
  return parts.join("  ·  ")
}

function summary(status) {
  if (!status.present) return status.error || "No Razer device found"
  var label = EFFECT_LABELS[status.effect] || "Custom"
  if (status.effect === "none") return "Lights off"
  return label + (status.random ? "  ·  random colours" : "") + (status.brightness !== null ? "  ·  " + status.brightness + "%" : "")
}

function hexColour(colour) {
  function part(value) { return ("0" + Math.round(value * 255).toString(16)).slice(-2) }
  return "#" + part(colour.r) + part(colour.g) + part(colour.b)
}

function sameColour(first, second) {
  return String(first).toLowerCase() === String(second).toLowerCase()
}
