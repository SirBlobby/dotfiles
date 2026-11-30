.pragma library

var SOURCE_OPTIONS = [
  { value: "auto", label: "Auto" },
  { value: "glass", label: "Glass" },
  { value: "feeder", label: "Feeder" },
  { value: "duplex", label: "Both sides" }
]

var COLOUR_OPTIONS = [
  { value: "colour", label: "Colour" },
  { value: "grey", label: "Grey" },
  { value: "bw", label: "B&W" }
]

var SIZE_OPTIONS = [
  { value: "a4", label: "A4" },
  { value: "letter", label: "Letter" },
  { value: "legal", label: "Legal" },
  { value: "max", label: "Max" }
]

var FORMAT_OPTIONS = [
  { value: "pdf", label: "PDF" },
  { value: "jpeg", label: "JPEG" }
]

var PREFERRED_DPI = ["100", "200", "300", "600"]

var SOURCE_HINTS = {
  auto: "Auto uses the feeder when paper is in it",
  glass: "Scans one page from the glass",
  feeder: "Scans every page in the feeder",
  duplex: "Scans both sides of every page in the feeder"
}

var TONER_COLOURS = {
  cyan: "#22c7d6",
  magenta: "#d64fc4",
  yellow: "#d6c94f"
}

function emptyStatus() {
  return {
    installed: true, printers: [], printer: "", reachable: false, state: "", problems: [],
    model: "", media: "", toners: [], jobs: [], paused: false, webUrl: "", error: "",
    scan: {
      available: false, scanning: false, startedAt: 0, error: "", lastFile: "", lastName: "",
      device: "", description: "", options: {}, searched: false, folder: "",
      settings: { source: "auto", colour: "colour", dpi: "300", size: "a4", format: "pdf", open: "off" }
    }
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

function displayName(status) {
  if (status.model) return status.model
  return String(status.printer || "Printer").replace(/_/g, " ")
}

function stateText(status) {
  if (!status.printer) return status.installed ? "No printer found" : "CUPS is not installed"
  if (!status.reachable) return "Not reachable"
  var parts = [status.state]
  return parts.concat(status.problems).join("  ·  ")
}

function hasProblem(status) {
  return !status.reachable || status.problems.length > 0 || status.paused
}

function tonerColour(toner, fallback) {
  var name = String(toner.name).toLowerCase()
  for (var key in TONER_COLOURS) if (name.indexOf(key) !== -1) return TONER_COLOURS[key]
  return fallback
}

function tonerLabel(toner) {
  var name = String(toner.name)
  var words = ["Black", "Cyan", "Magenta", "Yellow"]
  for (var i = 0; i < words.length; i++) if (name.toLowerCase().indexOf(words[i].toLowerCase()) !== -1) return words[i]
  return name
}

function levelsUnknown(status) {
  return status.toners.length > 0 && status.toners.every(function(toner) { return toner.level === null || toner.level === undefined })
}

function dpiOptions(scan) {
  var supported = scan.options && scan.options.resolutions ? scan.options.resolutions : []
  if (supported.length === 0) return PREFERRED_DPI
  var picked = PREFERRED_DPI.filter(function(value) { return supported.indexOf(value) !== -1 })
  return picked.length > 0 ? picked : supported.slice(0, 4)
}

function sourceOptions(scan) {
  var sources = scan.options && scan.options.sources ? scan.options.sources.join(" ").toLowerCase() : ""
  if (sources === "") return SOURCE_OPTIONS.slice(0, 3)
  return SOURCE_OPTIONS.filter(function(option) {
    if (option.value === "duplex") return sources.indexOf("duplex") !== -1
    if (option.value === "glass") return sources.indexOf("flatbed") !== -1 || sources.indexOf("platen") !== -1 || sources.indexOf("glass") !== -1
    return true
  })
}

function scannerText(scan) {
  if (!scan.available) return "Install sane and sane-airscan to scan"
  if (scan.scanning) return "Scanning..."
  if (scan.error) return scan.error
  return SOURCE_HINTS[scan.settings.source] || ""
}

function jobText(job) {
  if (job.state === "Printing" && job.page > 0) return "Printing  ·  page " + job.page
  return job.state
}
