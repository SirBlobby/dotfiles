import QtQuick
import qs.Commons

Item {
  id: root

  property real pressure: 0
  property string deviceName: ""
  property var strokes: []
  property var currentStroke: []

  function clear() {
    root.strokes = []
    root.currentStroke = []
    canvas.requestPaint()
  }

  Rectangle {
    anchors.fill: parent
    radius: Style.cardRadius
    color: Util.alpha(Colors.foreground, 0.03)
    border.width: 1
    border.color: Util.alpha(Colors.foreground, 0.2)
  }

  Text {
    visible: root.strokes.length === 0 && root.currentStroke.length === 0
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: "Draw here to test pressure"
    color: Qt.darker(Colors.foreground, 1.8)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Canvas {
    id: canvas
    anchors.fill: parent

    function drawStroke(context, stroke) {
      for (var index = 1; index < stroke.length; index++) {
        var from = stroke[index - 1]
        var to = stroke[index]
        context.beginPath()
        context.lineWidth = 0.5 + to.pressure * 7
        context.moveTo(from.x, from.y)
        context.lineTo(to.x, to.y)
        context.stroke()
      }
    }

    onPaint: {
      var context = getContext("2d")
      context.reset()
      context.strokeStyle = Colors.blue
      context.lineCap = "round"
      for (var index = 0; index < root.strokes.length; index++) drawStroke(context, root.strokes[index])
      drawStroke(context, root.currentStroke)
    }
  }

  PointHandler {
    id: pen
    acceptedDevices: PointerDevice.Stylus | PointerDevice.Mouse | PointerDevice.TouchScreen
    onActiveChanged: {
      if (active) {
        root.currentStroke = []
        sampler.start()
      } else {
        sampler.stop()
        if (root.currentStroke.length > 1) root.strokes = root.strokes.concat([root.currentStroke])
        root.currentStroke = []
        root.pressure = 0
        canvas.requestPaint()
      }
    }
  }

  Timer {
    id: sampler
    interval: 8
    repeat: true
    onTriggered: {
      var point = pen.point
      var isStylus = point.device && point.device.type === PointerDevice.Stylus
      var pressure = isStylus ? point.pressure : 0.5
      root.pressure = pressure
      root.deviceName = point.device ? point.device.name : ""
      var stroke = root.currentStroke
      var last = stroke.length > 0 ? stroke[stroke.length - 1] : null
      if (!last || Math.abs(last.x - point.position.x) + Math.abs(last.y - point.position.y) > 1) {
        root.currentStroke = stroke.concat([{ x: point.position.x, y: point.position.y, pressure: pressure }])
        canvas.requestPaint()
      }
    }
  }
}
