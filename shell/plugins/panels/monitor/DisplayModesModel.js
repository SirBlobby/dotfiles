function parseStatus(raw) {
  var parsed = []
  try {
    parsed = JSON.parse(String(raw || "[]"))
  } catch (error) {
    return []
  }
  if (!Array.isArray(parsed)) return []

  return parsed.map(function(monitor) {
    return {
      name: String(monitor.name || ""),
      description: String(monitor.description || ""),
      enabled: monitor.enabled === true,
      focused: monitor.focused === true,
      primary: monitor.primary === true,
      width: Number(monitor.width) || 0,
      height: Number(monitor.height) || 0,
      refreshRate: Number(monitor.refreshRate) || 0,
      mirrorOf: String(monitor.mirrorOf || "none"),
      modes: Array.isArray(monitor.modes) ? monitor.modes.map(String) : []
    }
  }).filter(function(monitor) { return monitor.name !== "" })
}

function layoutMode(monitors) {
  var enabled = monitors.filter(function(monitor) { return monitor.enabled })
  if (enabled.some(function(monitor) { return monitor.mirrorOf !== "none" })) return "duplicate"
  if (monitors.length > 1 && enabled.length === 1) return "only:" + enabled[0].name
  return "extend"
}

var EXTEND_GLYPH = "󰍺"
var DUPLICATE_GLYPH = "󰆏"
var MONITOR_GLYPH = "󰍹"
var LAPTOP_GLYPH = "󰌢"

function isInternal(name) {
  return /^(eDP|LVDS|DSI)-/.test(String(name || ""))
}

function monitorGlyph(name) {
  return isInternal(name) ? LAPTOP_GLYPH : MONITOR_GLYPH
}

function sharedModeOptions() {
  return [
    { id: "extend", label: "Extend", glyph: EXTEND_GLYPH, command: ["extend"] },
    { id: "duplicate", label: "Duplicate", glyph: DUPLICATE_GLYPH, command: ["duplicate"] }
  ]
}

function singleModeOptions(monitors) {
  return monitors.map(function(monitor) {
    return { id: "only:" + monitor.name, label: "Only " + monitor.name, glyph: monitorGlyph(monitor.name), command: ["only", monitor.name] }
  })
}

function parseMode(text) {
  var match = /^(\d+)x(\d+)@([\d.]+)/.exec(String(text || ""))
  if (!match) return null
  return { width: parseInt(match[1], 10), height: parseInt(match[2], 10), rate: parseFloat(match[3]) }
}

function resolutionOf(monitor) {
  return monitor && monitor.width > 0 ? monitor.width + "x" + monitor.height : ""
}

function resolutions(monitor) {
  if (!monitor) return []
  var seen = {}
  var list = []
  for (var i = 0; i < monitor.modes.length; i++) {
    var mode = parseMode(monitor.modes[i])
    if (!mode) continue
    var key = mode.width + "x" + mode.height
    if (seen[key]) continue
    seen[key] = true
    list.push({ key: key, pixels: mode.width * mode.height, width: mode.width })
  }
  list.sort(function(first, second) { return second.pixels - first.pixels || second.width - first.width })
  return list.map(function(entry) { return entry.key })
}

function refreshRates(monitor, resolution) {
  if (!monitor) return []
  var seen = {}
  var list = []
  for (var i = 0; i < monitor.modes.length; i++) {
    var mode = parseMode(monitor.modes[i])
    if (!mode || mode.width + "x" + mode.height !== resolution) continue
    var label = Math.round(mode.rate) + " Hz"
    if (seen[label]) continue
    seen[label] = true
    list.push({ label: label, rate: mode.rate, mode: resolution + "@" + mode.rate.toFixed(2) })
  }
  list.sort(function(first, second) { return second.rate - first.rate })
  return list
}

function bestModeFor(monitor, resolution) {
  var rates = refreshRates(monitor, resolution)
  return rates.length > 0 ? rates[0].mode : ""
}

function isCurrentRate(monitor, rate) {
  return !!monitor && Math.abs(monitor.refreshRate - rate) < 0.05
}

function summary(monitor) {
  if (!monitor) return ""
  var parts = []
  if (!monitor.enabled) parts.push("Off")
  else {
    parts.push(resolutionOf(monitor))
    parts.push(Math.round(monitor.refreshRate) + " Hz")
    if (monitor.mirrorOf !== "none") parts.push("Mirroring " + monitor.mirrorOf)
  }
  return parts.join(" · ")
}

function findMonitor(monitors, name) {
  for (var i = 0; i < monitors.length; i++) if (monitors[i].name === name) return monitors[i]
  return null
}

function defaultSelection(monitors, currentName) {
  if (findMonitor(monitors, currentName)) return currentName
  for (var i = 0; i < monitors.length; i++) if (monitors[i].primary) return monitors[i].name
  return monitors.length > 0 ? monitors[0].name : ""
}

if (typeof module !== "undefined") {
  module.exports = {
    parseStatus: parseStatus,
    layoutMode: layoutMode,
    isInternal: isInternal,
    monitorGlyph: monitorGlyph,
    sharedModeOptions: sharedModeOptions,
    singleModeOptions: singleModeOptions,
    parseMode: parseMode,
    resolutionOf: resolutionOf,
    resolutions: resolutions,
    refreshRates: refreshRates,
    bestModeFor: bestModeFor,
    isCurrentRate: isCurrentRate,
    summary: summary,
    findMonitor: findMonitor,
    defaultSelection: defaultSelection
  }
}
