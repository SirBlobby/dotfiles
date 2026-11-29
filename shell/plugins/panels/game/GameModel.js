.pragma library

var CONTROLLER_ICONS = {
  xbox: "󰖺",
  playstation: "󰐱",
  nintendo: "󰟡",
  steam: "󰓓",
  generic: "󰊴"
}

function emptyStatus() {
  return { controllers: [], keyboards: [], mice: [], input: "keyboard-mouse", gameMode: false, powerProfile: "", performanceAvailable: false }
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

function controllerIcon(kind) {
  return CONTROLLER_ICONS[kind] || CONTROLLER_ICONS.generic
}

function connectionIcon(connection) {
  if (connection === "bluetooth") return "󰂯"
  if (connection === "usb") return "󰕓"
  return ""
}

function batteryText(controller) {
  if (typeof controller.battery !== "number") return ""
  return controller.battery + "%" + (controller.charging ? " 󱐋" : "")
}

function inputTitle(status) {
  var count = status.controllers.length
  if (count === 0) return "Keyboard & mouse"
  return count === 1 ? "Controller" : count + " controllers"
}

function deskSummary(status) {
  var parts = []
  if (status.keyboards.length > 0) parts.push(status.keyboards.length === 1 ? "1 keyboard" : status.keyboards.length + " keyboards")
  if (status.mice.length > 0) parts.push(status.mice.length === 1 ? "1 mouse" : status.mice.length + " mice")
  return parts.length > 0 ? parts.join("  ·  ") : "No keyboard or mouse found"
}

function gameModeParts(status) {
  var parts = ["Do not disturb", "Stay awake", "Effects off"]
  if (status.performanceAvailable) parts.splice(2, 0, "Performance")
  return parts
}
