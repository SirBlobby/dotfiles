.pragma library

function fileName(path) {
  return String(path || "").replace(/^.*\//, "")
}

function displayName(path) {
  var name = fileName(path).replace(/\.[^.]+$/, "").replace(/^\d+_/, "")
  name = name.replace(/[-_]+/g, " ").trim()
  return name.length > 0 ? name.charAt(0).toUpperCase() + name.slice(1) : ""
}

function matches(path, query) {
  var words = String(query || "").toLowerCase().split(/\s+/).filter(function(word) { return word.length > 0 })
  var haystack = displayName(path).toLowerCase() + " " + fileName(path).toLowerCase()
  return words.every(function(word) { return haystack.indexOf(word) !== -1 })
}

function filtered(paths, query) {
  if (!query) return paths
  return paths.filter(function(path) { return matches(path, query) })
}

function parseList(raw) {
  return String(raw || "").split("\n").map(function(line) { return line.trim() }).filter(function(line) { return line.length > 0 })
}

function parseAssignments(raw) {
  var result = { global: "", monitors: {} }
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim()
    var split = line.indexOf("\t")
    if (split <= 0) continue
    var key = line.substring(0, split)
    var value = line.substring(split + 1)
    if (key === "*global*") result.global = value
    else result.monitors[key] = value
  }
  return result
}
