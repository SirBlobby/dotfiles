import QtQuick
import qs.Commons
import "GlobeMath.js" as GlobeMath
import "Places.js" as Places

Item {
  id: root

  property var markers: []
  property date now: new Date()
  property color foreground: Colors.foreground
  property color accent: Colors.accent
  property string fontFamily: Style.font.family
  property real centerLatitude: 20
  property real centerLongitude: 0
  property string hoveredMarkerId: ""

  readonly property var sun: GlobeMath.subsolarPoint(now)
  readonly property real radius: Math.max(1, Math.min(width, height) / 2 - Style.space(2))

  signal markerTapped(string markerId)

  function faceToward(latitude, longitude) {
    centerLatitude = Math.max(-60, Math.min(60, latitude))
    centerLongitude = GlobeMath.wrapLongitude(longitude)
  }

  function spin(degrees) {
    centerLongitude = GlobeMath.wrapLongitude(centerLongitude + degrees)
  }

  function currentView() {
    return {
      centerLatitude: root.centerLatitude,
      centerLongitude: root.centerLongitude,
      centerX: root.width / 2,
      centerY: root.height / 2,
      radius: root.radius
    }
  }

  function tint(alpha) {
    return Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, alpha)
  }

  function markerAt(x, y) {
    var view = currentView()
    var closestId = ""
    var closestDistance = Style.space(12)
    for (var i = 0; i < markers.length; i++) {
      var point = GlobeMath.project(markers[i].latitude, markers[i].longitude, view)
      if (!point.visible) continue
      var distance = Math.hypot(GlobeMath.screenX(point, view) - x, GlobeMath.screenY(point, view) - y)
      if (distance < closestDistance) {
        closestDistance = distance
        closestId = markers[i].id
      }
    }
    return closestId
  }

  function strokeVisibleLine(context, points, view) {
    var drawing = false
    for (var i = 0; i < points.length; i++) {
      var point = GlobeMath.project(points[i][1], points[i][0], view)
      if (!point.visible) {
        drawing = false
        continue
      }
      if (drawing) context.lineTo(GlobeMath.screenX(point, view), GlobeMath.screenY(point, view))
      else context.moveTo(GlobeMath.screenX(point, view), GlobeMath.screenY(point, view))
      drawing = true
    }
  }

  function drawGraticule(context, view) {
    context.beginPath()
    for (var longitude = -180; longitude < 180; longitude += 30) {
      var meridian = []
      for (var latitude = -80; latitude <= 80; latitude += 5) meridian.push([longitude, latitude])
      strokeVisibleLine(context, meridian, view)
    }
    for (var parallelLatitude = -60; parallelLatitude <= 60; parallelLatitude += 30) {
      var parallel = []
      for (var step = -180; step <= 180; step += 5) parallel.push([step, parallelLatitude])
      strokeVisibleLine(context, parallel, view)
    }
    context.strokeStyle = tint(0.08)
    context.lineWidth = 1
    context.stroke()
  }

  function traceOutline(context, outline, view) {
    var points = outline.map(function(pair) { return GlobeMath.project(pair[1], pair[0], view) })
    if (!points.some(function(point) { return point.visible })) return false

    context.beginPath()
    var started = false
    var lastEdgeAngle = null
    for (var i = 0; i < points.length; i++) {
      var point = points[i]
      if (point.visible) {
        var x = GlobeMath.screenX(point, view)
        var y = GlobeMath.screenY(point, view)
        if (started) context.lineTo(x, y)
        else context.moveTo(x, y)
        lastEdgeAngle = null
      } else {
        var angle = GlobeMath.edgeAngle(point)
        if (!started) context.moveTo(GlobeMath.edgeX(angle, view), GlobeMath.edgeY(angle, view))
        else if (lastEdgeAngle === null) context.lineTo(GlobeMath.edgeX(angle, view), GlobeMath.edgeY(angle, view))
        else context.arc(view.centerX, view.centerY, view.radius, lastEdgeAngle, angle, GlobeMath.shortestTurnIsAnticlockwise(lastEdgeAngle, angle))
        lastEdgeAngle = angle
      }
      started = true
    }
    context.closePath()
    return true
  }

  function drawLand(context, view) {
    context.fillStyle = tint(0.2)
    context.strokeStyle = tint(0.35)
    context.lineWidth = 1
    for (var i = 0; i < Places.LAND_OUTLINES.length; i++) {
      if (!traceOutline(context, Places.LAND_OUTLINES[i], view)) continue
      context.fill()
      context.stroke()
    }
  }

  function traceNight(context, view) {
    var points = GlobeMath.terminator(root.sun, 120).map(function(point) {
      return GlobeMath.project(point.latitude, point.longitude, view)
    })
    var nightCenter = GlobeMath.antisolarPoint(root.sun)
    var nightCenterPoint = GlobeMath.project(nightCenter.latitude, nightCenter.longitude, view)

    var start = -1
    for (var i = 0; i < points.length; i++) {
      var previous = points[(i - 1 + points.length) % points.length]
      if (points[i].visible && !previous.visible) {
        start = i
        break
      }
    }

    context.beginPath()
    if (start === -1) {
      if (!nightCenterPoint.visible) return false
      context.arc(view.centerX, view.centerY, view.radius, 0, 2 * Math.PI, false)
      return true
    }

    var visibleRun = []
    for (var step = 0; step < points.length; step++) {
      var point = points[(start + step) % points.length]
      if (!point.visible) break
      visibleRun.push(point)
    }

    context.moveTo(GlobeMath.screenX(visibleRun[0], view), GlobeMath.screenY(visibleRun[0], view))
    for (var j = 1; j < visibleRun.length; j++)
      context.lineTo(GlobeMath.screenX(visibleRun[j], view), GlobeMath.screenY(visibleRun[j], view))

    var fromAngle = GlobeMath.edgeAngle(visibleRun[visibleRun.length - 1])
    var toAngle = GlobeMath.edgeAngle(visibleRun[0])
    context.arc(view.centerX, view.centerY, view.radius, fromAngle, toAngle,
      GlobeMath.turnThroughIsAnticlockwise(fromAngle, toAngle, GlobeMath.edgeAngle(nightCenterPoint)))
    context.closePath()
    return true
  }

  function drawNight(context, view) {
    if (!traceNight(context, view)) return
    context.fillStyle = Qt.rgba(Colors.background.r, Colors.background.g, Colors.background.b, 0.45)
    context.fill()
    context.strokeStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.5)
    context.lineWidth = 1
    context.stroke()
  }

  function drawMarker(context, marker, view) {
    var point = GlobeMath.project(marker.latitude, marker.longitude, view)
    if (!point.visible) return
    var x = GlobeMath.screenX(point, view)
    var y = GlobeMath.screenY(point, view)
    var daylight = GlobeMath.isDaylight(marker.latitude, marker.longitude, root.sun)

    if (marker.home) {
      context.beginPath()
      context.arc(x, y, Style.space(7), 0, 2 * Math.PI, false)
      context.strokeStyle = root.accent
      context.lineWidth = 2
      context.stroke()
    }

    context.beginPath()
    context.arc(x, y, marker.saved ? Style.space(4) : Style.space(2.5), 0, 2 * Math.PI, false)
    context.fillStyle = marker.saved ? marker.color : tint(daylight ? 0.75 : 0.35)
    context.fill()
  }

  function drawLabel(context, marker, view) {
    var point = GlobeMath.project(marker.latitude, marker.longitude, view)
    if (!point.visible) return
    var x = GlobeMath.screenX(point, view)
    var y = GlobeMath.screenY(point, view)

    context.font = "bold " + Style.font.caption + "px \"" + root.fontFamily + "\""
    var padding = Style.space(4)
    var labelWidth = context.measureText(marker.name).width + padding * 2
    var labelHeight = Style.font.caption + padding * 2
    var labelX = x + Style.space(10) + labelWidth > root.width ? x - Style.space(10) - labelWidth : x + Style.space(10)
    var labelY = y - labelHeight / 2

    context.fillStyle = Qt.rgba(Colors.background.r, Colors.background.g, Colors.background.b, 0.85)
    context.fillRect(labelX, labelY, labelWidth, labelHeight)
    context.fillStyle = root.foreground
    context.textBaseline = "middle"
    context.fillText(marker.name, labelX + padding, y)
  }

  function paint(context) {
    var view = currentView()
    context.reset()

    context.save()
    context.beginPath()
    context.arc(view.centerX, view.centerY, view.radius, 0, 2 * Math.PI, false)
    context.fillStyle = tint(0.05)
    context.fill()
    context.clip()
    drawGraticule(context, view)
    drawLand(context, view)
    drawNight(context, view)
    context.restore()

    context.beginPath()
    context.arc(view.centerX, view.centerY, view.radius, 0, 2 * Math.PI, false)
    context.strokeStyle = tint(0.3)
    context.lineWidth = 1
    context.stroke()

    var labelled = []
    for (var i = 0; i < markers.length; i++) {
      drawMarker(context, markers[i], view)
      if (markers[i].saved || markers[i].id === root.hoveredMarkerId) labelled.push(markers[i])
    }
    for (var j = 0; j < labelled.length; j++) drawLabel(context, labelled[j], view)
  }

  onMarkersChanged: canvas.requestPaint()
  onSunChanged: canvas.requestPaint()
  onCenterLatitudeChanged: canvas.requestPaint()
  onCenterLongitudeChanged: canvas.requestPaint()
  onHoveredMarkerIdChanged: canvas.requestPaint()
  onForegroundChanged: canvas.requestPaint()
  onAccentChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent
    onPaint: root.paint(getContext("2d"))
  }

  MouseArea {
    id: pointer

    property real pressX: 0
    property real pressY: 0
    property real pressLatitude: 0
    property real pressLongitude: 0
    property bool dragging: false

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.hoveredMarkerId !== "" ? Qt.PointingHandCursor : (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)

    onPressed: function(mouse) {
      pressX = mouse.x
      pressY = mouse.y
      pressLatitude = root.centerLatitude
      pressLongitude = root.centerLongitude
      dragging = false
    }

    onPositionChanged: function(mouse) {
      if (!pressed) {
        root.hoveredMarkerId = root.markerAt(mouse.x, mouse.y)
        return
      }
      var movedX = mouse.x - pressX
      var movedY = mouse.y - pressY
      if (!dragging && Math.hypot(movedX, movedY) > 3) dragging = true
      if (!dragging) return
      var degreesPerPixel = 70 / root.radius
      root.centerLongitude = GlobeMath.wrapLongitude(pressLongitude - movedX * degreesPerPixel)
      root.centerLatitude = Math.max(-75, Math.min(75, pressLatitude + movedY * degreesPerPixel))
    }

    onReleased: function(mouse) {
      if (dragging) return
      var markerId = root.markerAt(mouse.x, mouse.y)
      if (markerId !== "") root.markerTapped(markerId)
    }

    onExited: root.hoveredMarkerId = ""
  }
}
