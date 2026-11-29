var DEGREES = Math.PI / 180
var SUNRISE_ELEVATION = Math.sin(-0.833 * DEGREES)

function wrapped(value, modulus) {
  return ((value % modulus) + modulus) % modulus
}

function wrapLongitude(longitude) {
  return wrapped(longitude + 180, 360) - 180
}

function project(latitude, longitude, view) {
  var latitudeRadians = latitude * DEGREES
  var longitudeDelta = (longitude - view.centerLongitude) * DEGREES
  var centerLatitude = view.centerLatitude * DEGREES
  var x = Math.cos(latitudeRadians) * Math.sin(longitudeDelta)
  var y = Math.cos(centerLatitude) * Math.sin(latitudeRadians)
    - Math.sin(centerLatitude) * Math.cos(latitudeRadians) * Math.cos(longitudeDelta)
  var depth = Math.sin(centerLatitude) * Math.sin(latitudeRadians)
    + Math.cos(centerLatitude) * Math.cos(latitudeRadians) * Math.cos(longitudeDelta)
  return { x: x, y: y, visible: depth >= 0 }
}

function screenX(point, view) {
  return view.centerX + view.radius * point.x
}

function screenY(point, view) {
  return view.centerY - view.radius * point.y
}

function edgeAngle(point) {
  return Math.atan2(-point.y, point.x)
}

function edgeX(angle, view) {
  return view.centerX + view.radius * Math.cos(angle)
}

function edgeY(angle, view) {
  return view.centerY + view.radius * Math.sin(angle)
}

function shortestTurnIsAnticlockwise(fromAngle, toAngle) {
  return wrapped(toAngle - fromAngle + Math.PI, 2 * Math.PI) - Math.PI < 0
}

function turnThroughIsAnticlockwise(fromAngle, toAngle, throughAngle) {
  var clockwiseSweep = wrapped(toAngle - fromAngle, 2 * Math.PI)
  return wrapped(throughAngle - fromAngle, 2 * Math.PI) > clockwiseSweep
}

function subsolarPoint(date) {
  var yearStart = Date.UTC(date.getUTCFullYear(), 0, 0)
  var dayOfYear = (date.getTime() - yearStart) / 86400000
  var declination = -23.44 * Math.cos(2 * Math.PI / 365 * (dayOfYear + 10))
  var utcHours = date.getUTCHours() + date.getUTCMinutes() / 60
  return { latitude: declination, longitude: wrapLongitude(-15 * (utcHours - 12)) }
}

function isDaylight(latitude, longitude, sun) {
  var latitudeRadians = latitude * DEGREES
  var sunLatitude = sun.latitude * DEGREES
  var elevation = Math.sin(latitudeRadians) * Math.sin(sunLatitude)
    + Math.cos(latitudeRadians) * Math.cos(sunLatitude) * Math.cos((longitude - sun.longitude) * DEGREES)
  return elevation > SUNRISE_ELEVATION
}

function terminator(sun, steps) {
  var sunLatitude = sun.latitude * DEGREES
  var points = []
  for (var i = 0; i < steps; i++) {
    var bearing = 2 * Math.PI * i / steps
    var latitude = Math.asin(Math.cos(sunLatitude) * Math.cos(bearing))
    var longitude = sun.longitude + Math.atan2(Math.sin(bearing) * Math.cos(sunLatitude), -Math.sin(sunLatitude) * Math.sin(latitude)) / DEGREES
    points.push({ latitude: latitude / DEGREES, longitude: wrapLongitude(longitude) })
  }
  return points
}

function antisolarPoint(sun) {
  return { latitude: -sun.latitude, longitude: wrapLongitude(sun.longitude + 180) }
}

if (typeof module !== "undefined") {
  module.exports = {
    wrapLongitude: wrapLongitude,
    project: project,
    screenX: screenX,
    screenY: screenY,
    edgeAngle: edgeAngle,
    edgeX: edgeX,
    edgeY: edgeY,
    shortestTurnIsAnticlockwise: shortestTurnIsAnticlockwise,
    turnThroughIsAnticlockwise: turnThroughIsAnticlockwise,
    subsolarPoint: subsolarPoint,
    isDaylight: isDaylight,
    terminator: terminator,
    antisolarPoint: antisolarPoint
  }
}
