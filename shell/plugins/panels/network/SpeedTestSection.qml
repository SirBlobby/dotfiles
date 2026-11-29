import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

Column {
  id: root

  property color foreground: Colors.foreground
  property color urgent: Colors.urgent
  property string fontFamily: Style.font.family

  property bool shown: false
  property bool running: false
  property bool stopping: false
  property string phase: ""
  property real downloadMbps: 0
  property real uploadMbps: 0
  property real pingMilliseconds: -1
  property real jitterMilliseconds: -1
  property real packetLoss: -1
  property string serverName: ""
  property string resultUrl: ""
  property string error: ""
  property string stderrText: ""

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var scaleStops: [50, 100, 250, 500, 1000, 2500, 5000, 10000]
  readonly property real fullScale: scaleFor(Math.max(downloadMbps, uploadMbps))
  readonly property string statusText: {
    if (error !== "") return "Failed"
    if (phase === "connect") return "Finding a server..."
    if (phase === "ping") return "Measuring ping..."
    if (phase === "down") return "Testing download..."
    if (phase === "up") return "Testing upload..."
    if (resultUrl !== "" || (!running && downloadMbps > 0)) return "Done"
    return ""
  }

  function scaleFor(value) {
    for (var i = 0; i < scaleStops.length; i++) if (value <= scaleStops[i]) return scaleStops[i]
    return scaleStops[scaleStops.length - 1]
  }

  function start() {
    shown = true
    if (process.running) return
    error = ""
    stderrText = ""
    downloadMbps = 0
    uploadMbps = 0
    pingMilliseconds = -1
    jitterMilliseconds = -1
    packetLoss = -1
    serverName = ""
    resultUrl = ""
    phase = "connect"
    running = true
    stopping = false
    process.running = true
  }

  function stop() {
    if (!process.running) return
    stopping = true
    process.running = false
  }

  function toggle() {
    if (running) stop()
    else start()
  }

  function hide() {
    stop()
    shown = false
  }

  function readLine(line) {
    var text = String(line || "")
    var space = text.indexOf(" ")
    var kind = space === -1 ? text : text.slice(0, space)
    var rest = space === -1 ? "" : text.slice(space + 1)
    var values = rest.split(" ")

    if (kind === "server") {
      serverName = rest
    } else if (kind === "ping") {
      phase = "ping"
      pingMilliseconds = parseFloat(values[0])
    } else if (kind === "down") {
      phase = "down"
      downloadMbps = parseFloat(values[0]) || 0
    } else if (kind === "up") {
      phase = "up"
      uploadMbps = parseFloat(values[0]) || 0
    } else if (kind === "result") {
      downloadMbps = parseFloat(values[0]) || downloadMbps
      uploadMbps = parseFloat(values[1]) || uploadMbps
      pingMilliseconds = parseFloat(values[2])
      jitterMilliseconds = parseFloat(values[3])
      packetLoss = parseFloat(values[4])
      resultUrl = values[5] || ""
    }
  }

  function formatMbps(value) {
    if (!(value > 0)) return "--"
    return value < 10 ? value.toFixed(1) : String(Math.round(value))
  }

  function formatMilliseconds(value) {
    return value >= 0 ? (value < 10 ? value.toFixed(1) : String(Math.round(value))) + " ms" : "--"
  }

  spacing: Style.space(12)
  visible: shown

  Process {
    id: process
    command: ["blob-network-speedtest"]
    stdout: SplitParser { onRead: function(line) { root.readLine(line) } }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.stderrText = String(text || "").trim()
        if (root.error !== "" && root.stderrText !== "") root.error = root.stderrText
      }
    }
    onExited: function(exitCode) {
      if (!root.stopping && exitCode !== 0) root.error = root.stderrText || "Speed test failed"
      root.running = false
      root.stopping = false
      root.phase = ""
    }
  }

  component Gauge: Column {
    id: gauge

    property string label: ""
    property real value: 0
    property bool live: false

    spacing: Style.space(6)

    Row {
      spacing: Style.space(6)

      Text {
        anchors.baseline: gaugeValue.baseline
        textFormat: Text.PlainText
        text: gauge.label
        color: gauge.live ? Colors.accent : root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }

    Row {
      spacing: Style.space(6)

      Text {
        id: gaugeValue
        textFormat: Text.PlainText
        text: root.formatMbps(gauge.value)
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
        font.bold: true
      }

      Text {
        anchors.baseline: gaugeValue.baseline
        textFormat: Text.PlainText
        text: "Mbps"
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    Rectangle {
      width: gauge.width
      height: Style.space(5)
      radius: height / 2
      color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.12)

      Rectangle {
        width: parent.width * Math.max(0, Math.min(1, gauge.value / root.fullScale))
        height: parent.height
        radius: parent.radius
        color: gauge.live ? Colors.accent : root.foreground

        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      }
    }
  }

  component Stat: Column {
    property string label: ""
    property string value: ""

    spacing: Style.space(2)

    Text {
      textFormat: Text.PlainText
      text: parent.label
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      textFormat: Text.PlainText
      text: parent.value
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
    }
  }

  Item {
    width: parent.width
    height: Math.max(sectionHeader.implicitHeight, controls.implicitHeight)

    PanelSectionHeader {
      id: sectionHeader
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: "SPEED TEST"
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Row {
      id: controls
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(8)

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.statusText
        color: root.error !== "" ? root.urgent : root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Button {
        text: root.running ? "Stop" : "Run again"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        bordered: true
        onClicked: root.toggle()
      }

      Button {
        iconText: "✕"
        tooltipText: "Hide speed test"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        onClicked: root.hide()
      }
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(20)

    Gauge {
      width: (parent.width - parent.spacing) / 2
      label: "DOWNLOAD"
      value: root.downloadMbps
      live: root.phase === "down"
    }

    Gauge {
      width: (parent.width - parent.spacing) / 2
      label: "UPLOAD"
      value: root.uploadMbps
      live: root.phase === "up"
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(24)

    Stat {
      label: "Ping"
      value: root.formatMilliseconds(root.pingMilliseconds)
    }

    Stat {
      label: "Jitter"
      value: root.formatMilliseconds(root.jitterMilliseconds)
    }

    Stat {
      label: "Packet loss"
      value: root.packetLoss >= 0 ? root.packetLoss.toFixed(1) + "%" : "--"
    }
  }

  Text {
    visible: root.serverName !== ""
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: "Server: " + root.serverName
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  Text {
    visible: root.error !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.error
    color: root.urgent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  Text {
    visible: root.resultUrl !== ""
    textFormat: Text.PlainText
    text: "View full result on speedtest.net"
    color: resultMouse.containsMouse ? Colors.accent : root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.underline: resultMouse.containsMouse

    MouseArea {
      id: resultMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Qt.openUrlExternally(root.resultUrl)
    }
  }
}
