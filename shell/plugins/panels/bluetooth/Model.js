function deviceLabel(device) {
  if (!device) return ""
  return String(device.deviceName || device.name || "").trim()
}

function deviceDetail(status, address) {
  var parts = []
  var statusText = String(status || "").trim()
  var addressText = String(address || "").trim().toUpperCase()

  if (statusText !== "") parts.push(statusText)
  if (addressText !== "") parts.push(addressText)

  return parts.join(" · ")
}

function toArray(values) {
  if (!values) return []
  if (Array.isArray(values)) return values.slice()

  var length = Number(values.length || 0)
  if (!isFinite(length) || length <= 0) return []

  var list = []
  for (var i = 0; i < length; i++) list.push(values[i])
  return list
}

function isUuidLike(value) {
  var text = String(value || "").trim()
  if (text === "") return false
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(text)
    || /^[0-9a-f]{32}$/i.test(text)
    || /^0x[0-9a-f]{4,32}$/i.test(text)
    || /^0000[0-9a-f]{4}-0000-1000-8000-00805f9b34fb$/i.test(text)
}

function isAddressLike(value) {
  var text = String(value || "").trim()
  return /^([0-9a-f]{2}[:-]){5}[0-9a-f]{2}$/i.test(text)
}

function normalizedAddress(value) {
  return String(value || "").trim().toLowerCase().replace(/[^0-9a-f]/g, "")
}

function hasHumanName(device) {
  var label = deviceLabel(device)
  return label !== "" && !isUuidLike(label) && !isAddressLike(label)
}

function nodeProps(node) {
  return node && node.ready && node.properties ? node.properties : {}
}

function nodeText(node) {
  var props = nodeProps(node)
  return [
    node ? node.name : "",
    node ? node.description : "",
    node ? node.nickname : "",
    node ? node.nick : "",
    props["node.name"],
    props["node.description"],
    props["node.nick"],
    props["device.name"],
    props["device.description"],
    props["device.product.name"],
    props["device.alias"],
    props["device.string"],
    props["api.bluez5.address"],
    props["bluez5.address"],
    props["media.name"]
  ].join(" ").toLowerCase()
}

function bluetoothSinkMatchesDevice(node, device) {
  if (!node || !node.isSink || node.isStream || !device) return false

  var address = normalizedAddress(device.address)
  var text = nodeText(node)
  if (address !== "" && normalizedAddress(text).indexOf(address) !== -1) return true

  var label = deviceLabel(device).toLowerCase()
  return label !== "" && text.indexOf(label) !== -1
}

function sortedByLabel(devices) {
  var list = toArray(devices)
  list.sort(function(a, b) { return deviceLabel(a).localeCompare(deviceLabel(b)) })
  return list
}

// Primitives-only projection of a BlueZ device for list-model rows. Holding
// the Device QObject in model data puts a live wrapper into every delegate's
// var property, and BlueZ churn (discovery timeouts, unpair) can destroy the
// object while a delegate is still incubating, which segfaults quickshell.
// Actions resolve the backend object via Panel.deviceFor().
function deviceRow(d) {
  if (!d) return null
  var kind = deviceKind(d.icon, deviceLabel(d))
  return {
    address: d.address || "",
    name: d.name || "",
    deviceName: d.deviceName || "",
    connected: !!d.connected,
    state: d.state !== undefined ? d.state : -1,
    batteryAvailable: !!d.batteryAvailable,
    battery: d.battery !== undefined ? d.battery : 0,
    pairing: !!d.pairing,
    paired: !!(d.paired || d.bonded),
    trusted: !!d.trusted,
    kindLabel: kind.label,
    kindGlyph: kind.glyph
  }
}

var GENERIC_DEVICE = { label: "Bluetooth device", glyph: "󰂯", icons: [], words: [] }

var DEVICE_KINDS = [
  { label: "Headset", glyph: "󰋎", icons: ["audio-headset"], words: ["headset"] },
  { label: "Headphones", glyph: "󰋋", icons: ["audio-headphones"], words: ["headphone", "buds", "airpods", "wh-1000", "wf-1000", "beats"] },
  { label: "Speaker", glyph: "󰓃", icons: ["audio-speakers", "audio-card"], words: ["speaker", "soundbar", "soundlink", "jbl", "sonos"] },
  { label: "Phone", glyph: "󰄜", icons: ["phone"], words: ["phone", "iphone", "pixel", "galaxy"] },
  { label: "Computer", glyph: "󰌢", icons: ["computer"], words: ["laptop", "macbook", "desktop", "thinkpad"] },
  { label: "Mouse", glyph: "󰍽", icons: ["input-mouse"], words: ["mouse", "trackpad", "mx master", "mx anywhere"] },
  { label: "Keyboard", glyph: "󰌌", icons: ["input-keyboard"], words: ["keyboard", "mx keys"] },
  { label: "Controller", glyph: "󰊴", icons: ["input-gaming"], words: ["controller", "gamepad", "dualsense", "dualshock", "joy-con"] },
  { label: "Tablet", glyph: "󰓶", icons: ["input-tablet"], words: ["ipad", "tablet"] },
  { label: "Watch", glyph: "󰖉", icons: [], words: ["watch"] },
  { label: "Display", glyph: "󰔂", icons: ["video-display"], words: ["television", "smart tv"] },
  { label: "Camera", glyph: "󰖠", icons: ["camera-video", "camera-photo"], words: ["camera", "webcam"] },
  { label: "Printer", glyph: "󰐪", icons: ["printer"], words: ["printer"] }
]

function deviceKind(iconName, name) {
  var icon = String(iconName || "").trim().toLowerCase()
  var label = String(name || "").trim().toLowerCase()
  var i
  for (i = 0; i < DEVICE_KINDS.length; i++)
    if (icon !== "" && DEVICE_KINDS[i].icons.indexOf(icon) !== -1) return DEVICE_KINDS[i]
  for (i = 0; i < DEVICE_KINDS.length; i++) {
    var words = DEVICE_KINDS[i].words
    for (var w = 0; w < words.length; w++)
      if (label.indexOf(words[w]) !== -1) return DEVICE_KINDS[i]
  }
  return GENERIC_DEVICE
}

var BATTERY_GLYPHS = [
  "󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾",
  "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"
]

function batteryGlyph(fraction) {
  var level = Math.max(0, Math.min(10, Math.round((Number(fraction) || 0) * 10)))
  return BATTERY_GLYPHS[level]
}

function batteryPercent(fraction) {
  return Math.round(Math.max(0, Math.min(1, Number(fraction) || 0)) * 100)
}

function pairingLabel(row, discovered) {
  if (!row) return ""
  if (row.connected) return "Connected"
  if (discovered) return "Not paired"
  if (row.paired) return row.trusted ? "Paired, trusted" : "Paired"
  return row.trusted ? "Trusted" : "Saved"
}

function deviceSummary(row, statusText, discovered) {
  if (!row) return ""
  var parts = [row.kindLabel || GENERIC_DEVICE.label]
  var status = String(statusText || "").trim()
  parts.push(status !== "" ? status : pairingLabel(row, discovered))
  return parts.join(" · ")
}

function deviceLists(devices) {
  var values = toArray(devices)
  var connected = []
  var known = []
  var discovered = []

  for (var i = 0; i < values.length; i++) {
    var d = values[i]
    if (!d || !hasHumanName(d)) continue
    if (d.connected) connected.push(d)
    else if (d.paired || d.bonded || d.trusted) known.push(d)
    else discovered.push(d)
  }

  return {
    connected: sortedByLabel(connected),
    known: sortedByLabel(known),
    discovered: sortedByLabel(discovered)
  }
}

function cloneMap(map) {
  var next = ({})
  for (var key in map || {}) next[key] = map[key]
  return next
}

function pendingAction(actions, address) {
  return address && actions && actions[address] ? actions[address] : ""
}

function withPendingAction(actions, address, action) {
  var next = cloneMap(actions)
  if (!address) return next
  if (action) next[address] = action
  else delete next[address]
  return next
}

function visibleSections(lists, discovering) {
  var sections = []
  if (lists && lists.connected && lists.connected.length > 0) sections.push("connected")
  if (lists && lists.known && lists.known.length > 0) sections.push("known")
  if (discovering && lists && lists.discovered && lists.discovered.length > 0) sections.push("discovered")
  return sections
}

function sectionDevices(lists, section) {
  if (!lists) return []
  if (section === "connected") return lists.connected || []
  if (section === "known") return lists.known || []
  if (section === "discovered") return lists.discovered || []
  return []
}

if (typeof module !== "undefined") {
  module.exports = {
    deviceLabel: deviceLabel,
    deviceDetail: deviceDetail,
    toArray: toArray,
    isUuidLike: isUuidLike,
    isAddressLike: isAddressLike,
    normalizedAddress: normalizedAddress,
    hasHumanName: hasHumanName,
    nodeProps: nodeProps,
    nodeText: nodeText,
    bluetoothSinkMatchesDevice: bluetoothSinkMatchesDevice,
    sortedByLabel: sortedByLabel,
    deviceRow: deviceRow,
    deviceKind: deviceKind,
    batteryGlyph: batteryGlyph,
    batteryPercent: batteryPercent,
    pairingLabel: pairingLabel,
    deviceSummary: deviceSummary,
    deviceLists: deviceLists,
    cloneMap: cloneMap,
    pendingAction: pendingAction,
    withPendingAction: withPendingAction,
    visibleSections: visibleSections,
    sectionDevices: sectionDevices
  }
}
