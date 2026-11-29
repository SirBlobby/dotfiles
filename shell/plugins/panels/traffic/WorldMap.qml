import QtQuick
import qs.Commons
import "../world-clock/Places.js" as Places
import "WorldMapMath.js" as WorldMapMath

Item {
  id: root

  property var markers: []
  property var home: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property string hoveredMarkerId: ""

  readonly property var landDots: WorldMapMath.landDots(Places.LAND_OUTLINES)
  readonly property var hoveredMarker: markerById(hoveredMarkerId)

  implicitHeight: width / WorldMapMath.aspectRatio()

  function markerById(id) {
    for (var i = 0; i < markers.length; i++)
      if (markers[i].id === id) return markers[i]
    return null
  }

  function tint(color, alpha) {
    var resolved = Qt.lighter(color, 1.0)
    return Qt.rgba(resolved.r, resolved.g, resolved.b, alpha)
  }

  function markerX(marker) { return WorldMapMath.projectX(marker.longitude, mapCanvas.width) }
  function markerY(marker) { return WorldMapMath.projectY(marker.latitude, mapCanvas.height) }

  function markerAt(x, y) {
    var closestId = ""
    var closestDistance = Style.space(10)
    for (var i = 0; i < markers.length; i++) {
      var distance = Math.hypot(markerX(markers[i]) - x, markerY(markers[i]) - y)
      if (distance < closestDistance) {
        closestDistance = distance
        closestId = markers[i].id
      }
    }
    return closestId
  }

  function paintLand(context) {
    var dotRadius = Math.max(1, mapCanvas.width / 520)
    context.fillStyle = tint(root.foreground, 0.16)
    for (var i = 0; i < landDots.length; i++) {
      context.beginPath()
      context.arc(WorldMapMath.projectX(landDots[i][0], mapCanvas.width), WorldMapMath.projectY(landDots[i][1], mapCanvas.height), dotRadius, 0, Math.PI * 2)
      context.fill()
    }
  }

  function paintArcs(context) {
    if (!home) return
    var homeX = WorldMapMath.projectX(home.longitude, mapCanvas.width)
    var homeY = WorldMapMath.projectY(home.latitude, mapCanvas.height)
    for (var i = 0; i < markers.length; i++) {
      var marker = markers[i]
      var targetX = markerX(marker)
      var targetY = markerY(marker)
      var control = WorldMapMath.arcControlPoint(homeX, homeY, targetX, targetY)
      var highlighted = marker.id === root.hoveredMarkerId
      context.beginPath()
      context.moveTo(homeX, homeY)
      context.quadraticCurveTo(control.x, control.y, targetX, targetY)
      context.strokeStyle = tint(marker.color, highlighted ? 0.9 : (marker.active ? 0.55 : 0.25))
      context.lineWidth = highlighted ? 2 : 1.2
      context.stroke()
    }
  }

  function paintMarkers(context) {
    for (var i = 0; i < markers.length; i++) {
      var marker = markers[i]
      var x = markerX(marker)
      var y = markerY(marker)
      var radius = Math.min(7, 2.5 + Math.sqrt(marker.connections))
      if (marker.active) {
        context.beginPath()
        context.arc(x, y, radius * 2.2, 0, Math.PI * 2)
        context.fillStyle = tint(marker.color, 0.18)
        context.fill()
      }
      context.beginPath()
      context.arc(x, y, radius, 0, Math.PI * 2)
      context.fillStyle = tint(marker.color, marker.id === root.hoveredMarkerId ? 1 : 0.85)
      context.fill()
    }
    if (!home) return
    var homeX = WorldMapMath.projectX(home.longitude, mapCanvas.width)
    var homeY = WorldMapMath.projectY(home.latitude, mapCanvas.height)
    context.beginPath()
    context.arc(homeX, homeY, 5, 0, Math.PI * 2)
    context.fillStyle = root.foreground
    context.fill()
    context.beginPath()
    context.arc(homeX, homeY, 9, 0, Math.PI * 2)
    context.strokeStyle = tint(root.foreground, 0.4)
    context.lineWidth = 1.5
    context.stroke()
  }

  onMarkersChanged: mapCanvas.requestPaint()
  onHomeChanged: mapCanvas.requestPaint()
  onHoveredMarkerIdChanged: mapCanvas.requestPaint()
  onForegroundChanged: mapCanvas.requestPaint()

  Canvas {
    id: mapCanvas
    anchors.fill: parent
    renderStrategy: Canvas.Cooperative
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
      var context = getContext("2d")
      context.reset()
      root.paintLand(context)
      root.paintArcs(context)
      root.paintMarkers(context)
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onPositionChanged: function(mouse) { root.hoveredMarkerId = root.markerAt(mouse.x, mouse.y) }
    onExited: root.hoveredMarkerId = ""
  }

  Rectangle {
    visible: root.hoveredMarker !== null
    x: root.hoveredMarker ? Math.max(0, Math.min(root.width - width, root.markerX(root.hoveredMarker) - width / 2)) : 0
    y: root.hoveredMarker ? Math.max(0, root.markerY(root.hoveredMarker) - height - Style.space(12)) : 0
    width: tooltipText.implicitWidth + Style.space(16)
    height: tooltipText.implicitHeight + Style.space(10)
    radius: Style.cornerRadius
    color: Util.alpha(Colors.background, 0.95)
    border.width: 1
    border.color: Util.alpha(root.foreground, 0.2)

    Text {
      id: tooltipText
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: root.hoveredMarker ? root.hoveredMarker.name : ""
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
