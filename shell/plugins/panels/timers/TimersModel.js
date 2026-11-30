.pragma library

var DAY_LETTERS = ["M", "T", "W", "T", "F", "S", "S"]
var DAY_NAMES = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
var PRESETS = [
  { label: "1 min", value: "1m" },
  { label: "3 min", value: "3m" },
  { label: "5 min", value: "5m" },
  { label: "10 min", value: "10m" },
  { label: "15 min", value: "15m" },
  { label: "25 min", value: "25m" },
  { label: "30 min", value: "30m" },
  { label: "1 hour", value: "1h" }
]

function emptyStatus() {
  return { alarms: [], timers: [], stopwatch: { running: false, startedAt: 0, elapsedBefore: 0, laps: [] }, now: 0, nextAlarm: null, ringing: null }
}

function parseStatus(text) {
  try {
    var parsed = JSON.parse(String(text || "{}"))
    var status = emptyStatus()
    for (var key in parsed) if (parsed[key] !== undefined) status[key] = parsed[key]
    return status
  } catch (error) {
    return null
  }
}

function pad(value) {
  return value < 10 ? "0" + value : String(value)
}

function clock(totalSeconds) {
  var seconds = Math.max(0, Math.floor(totalSeconds))
  var hours = Math.floor(seconds / 3600)
  var minutes = Math.floor((seconds % 3600) / 60)
  var rest = seconds % 60
  return hours > 0 ? hours + ":" + pad(minutes) + ":" + pad(rest) : pad(minutes) + ":" + pad(rest)
}

function stopwatchText(milliseconds) {
  var total = Math.max(0, Math.floor(milliseconds))
  var hundredths = Math.floor((total % 1000) / 10)
  return clock(total / 1000) + "." + pad(hundredths)
}

function timerSeconds(timer, nowMs) {
  if (timer.state === "running") return Math.max(0, (timer.endsAt - nowMs) / 1000)
  return timer.remaining || 0
}

function stopwatchElapsed(watch, nowMs) {
  return watch.elapsedBefore + (watch.running ? nowMs - watch.startedAt : 0)
}

function daysText(days) {
  if (!days || days.length === 0) return "Once"
  if (days.length === 7) return "Every day"
  if (days.length === 5 && days.indexOf(5) === -1 && days.indexOf(6) === -1) return "Weekdays"
  if (days.length === 2 && days.indexOf(5) !== -1 && days.indexOf(6) !== -1) return "Weekends"
  return days.map(function(day) { return DAY_NAMES[day].charAt(0).toUpperCase() + DAY_NAMES[day].slice(1) }).join(", ")
}

function daysArgument(days) {
  if (days.length === 0) return "once"
  return days.slice().sort().map(function(day) { return DAY_NAMES[day] }).join(",")
}

function inText(minutes) {
  if (minutes === undefined || minutes === null) return ""
  var hours = Math.floor(minutes / 60)
  var rest = minutes % 60
  if (hours >= 24) return "in " + Math.floor(hours / 24) + "d " + (hours % 24) + "h"
  if (hours > 0) return "in " + hours + "h " + rest + "m"
  return "in " + rest + "m"
}

function validTime(text) {
  return /^([01]?\d|2[0-3]):[0-5]\d$/.test(String(text).trim())
}
