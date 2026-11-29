function connectionKey(connection) {
  return connection.app + "|" + connection.pid + "|" + connection.local + "|" + connection.remoteAddress + ":" + connection.remotePort
}

function withRates(connections, previous, seconds) {
  var counters = {}
  var withSpeed = connections.map(function(connection) {
    var key = connectionKey(connection)
    var before = previous[key]
    counters[key] = { sent: connection.sent, received: connection.received }
    var copy = {}
    for (var field in connection) copy[field] = connection[field]
    copy.key = key
    copy.upload = before && seconds > 0 ? Math.max(0, connection.sent - before.sent) / seconds : 0
    copy.download = before && seconds > 0 ? Math.max(0, connection.received - before.received) / seconds : 0
    return copy
  })
  return { connections: withSpeed, counters: counters }
}

function appTotals(connections) {
  var byApp = {}
  for (var i = 0; i < connections.length; i++) {
    var connection = connections[i]
    var app = byApp[connection.app] || (byApp[connection.app] = { name: connection.app, upload: 0, download: 0, connections: 0, places: {} })
    app.upload += connection.upload
    app.download += connection.download
    app.connections++
    if (connection.country) app.places[connection.country] = true
  }
  var apps = Object.keys(byApp).map(function(name) {
    var app = byApp[name]
    app.countries = Object.keys(app.places).length
    delete app.places
    return app
  })
  apps.sort(function(first, second) {
    return (second.upload + second.download) - (first.upload + first.download) || second.connections - first.connections
  })
  return apps
}

function totals(apps) {
  return apps.reduce(function(sum, app) {
    return { upload: sum.upload + app.upload, download: sum.download + app.download }
  }, { upload: 0, download: 0 })
}

var APP_COLORS = ["#7aa2f7", "#ad8ee6", "#9ece6a", "#e0af68", "#7dcfff", "#f7768e", "#73daca", "#ff9e64"]

function appColor(name) {
  var hash = 0
  var text = String(name || "")
  for (var i = 0; i < text.length; i++) hash = (hash * 31 + text.charCodeAt(i)) | 0
  return APP_COLORS[Math.abs(hash) % APP_COLORS.length]
}

function mapMarkers(connections) {
  var byPlace = {}
  var markers = []
  for (var i = 0; i < connections.length; i++) {
    var connection = connections[i]
    if (typeof connection.latitude !== "number" || typeof connection.longitude !== "number") continue
    var id = connection.latitude.toFixed(1) + "," + connection.longitude.toFixed(1)
    var marker = byPlace[id]
    if (!marker) {
      marker = { id: id, latitude: connection.latitude, longitude: connection.longitude, apps: [], connections: 0, rate: 0, place: placeLabel(connection) }
      byPlace[id] = marker
      markers.push(marker)
    }
    if (marker.apps.indexOf(connection.app) === -1) marker.apps.push(connection.app)
    marker.connections++
    marker.rate += connection.upload + connection.download
  }
  return markers.map(function(marker) {
    marker.color = appColor(marker.apps[0])
    marker.active = marker.rate > 0
    marker.name = marker.place + " \u2014 " + marker.apps.join(", ")
    return marker
  })
}

function placeCount(connections) {
  var places = {}
  var countries = {}
  for (var i = 0; i < connections.length; i++) {
    if (typeof connections[i].latitude !== "number") continue
    places[connections[i].latitude.toFixed(1) + "," + connections[i].longitude.toFixed(1)] = true
    if (connections[i].country) countries[connections[i].country] = true
  }
  return { places: Object.keys(places).length, countries: Object.keys(countries).length }
}

function placeLabel(connection) {
  var parts = []
  if (connection.city) parts.push(connection.city)
  if (connection.country) parts.push(connection.country)
  return parts.join(", ")
}

function formatRate(bytesPerSecond) {
  var value = Number(bytesPerSecond) || 0
  if (value >= 1048576) return (value / 1048576).toFixed(1) + " MB/s"
  if (value >= 1024) return (value / 1024).toFixed(1) + " KB/s"
  return Math.round(value) + " B/s"
}

function endpointLabel(connection) {
  var address = String(connection.remoteAddress || "")
  if (address.indexOf(":") !== -1) address = "[" + address + "]"
  return address + ":" + connection.remotePort + (connection.service ? " (" + connection.service + ")" : "")
}

function timeAgo(seconds, nowMs) {
  if (!(seconds > 0)) return ""
  var elapsed = Math.max(0, Math.floor(nowMs / 1000 - seconds))
  if (elapsed < 60) return "now"
  if (elapsed < 3600) return Math.floor(elapsed / 60) + "m"
  return Math.floor(elapsed / 3600) + "h"
}
