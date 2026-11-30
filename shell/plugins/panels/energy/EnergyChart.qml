import QtQuick
import qs.Commons

Item {
  id: root

  property var points: []
  property string unit: "W"
  property color lineColor: Colors.blue

  readonly property real peak: Math.max.apply(null, [0.001].concat(points))

  onPointsChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent

    onPaint: {
      var context = getContext("2d")
      context.reset()
      var values = root.points
      if (!values || values.length < 2) return
      var top = 4
      var usable = height - top
      var step = width / (values.length - 1)
      context.beginPath()
      context.moveTo(0, height)
      for (var index = 0; index < values.length; index++) {
        context.lineTo(index * step, top + usable * (1 - values[index] / root.peak))
      }
      context.lineTo(width, height)
      context.closePath()
      context.fillStyle = Util.alpha(root.lineColor, 0.18)
      context.fill()
      context.beginPath()
      for (var point = 0; point < values.length; point++) {
        var x = point * step
        var y = top + usable * (1 - values[point] / root.peak)
        if (point === 0) context.moveTo(x, y)
        else context.lineTo(x, y)
      }
      context.strokeStyle = root.lineColor
      context.lineWidth = 1.5
      context.stroke()
    }
  }

  Text {
    anchors.right: parent.right
    anchors.top: parent.top
    textFormat: Text.PlainText
    text: "peak " + (root.unit === "W" ? Math.round(root.peak) + " W" : root.peak.toFixed(2) + " kWh")
    color: Qt.darker(Colors.foreground, 1.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
