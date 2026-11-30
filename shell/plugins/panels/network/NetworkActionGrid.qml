import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons

GridLayout {
  id: root

  property var tileIds: []
  property string cursorTileId: ""
  property bool speedTestRunning: false
  property var unavailableReasons: ({})
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property string netbirdSummary: "Mesh VPN"

  signal tileHovered(string tileId)
  signal tileActivated(string tileId)

  readonly property var tileDetails: ({
    qr: { icon: "󰐲", title: "Share Wi-Fi", subtitle: unavailableReasons.qr || "QR code" },
    hotspot: { icon: "󰖙", title: "Hotspot", subtitle: "Share this connection" },
    speed: { icon: "󰓅", title: "Speed test", subtitle: speedTestRunning ? "Running…" : "Speedtest by Ookla" },
    traffic: { icon: "󰌘", title: "Traffic", subtitle: "Connections and firewall" },
    netbird: { icon: "󰢭", title: "NetBird", subtitle: netbirdSummary }
  })

  columns: 2
  columnSpacing: Style.space(8)
  rowSpacing: Style.space(8)

  Timer {
    interval: 10000
    running: root.visible
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!netbirdProbe.running) netbirdProbe.running = true
  }

  Process {
    id: netbirdProbe
    command: ["blob-netbird", "summary"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = String(text || "").trim()
        if (line !== "") root.netbirdSummary = line
      }
    }
  }

  Repeater {
    model: root.tileIds

    Rectangle {
      id: tile

      required property string modelData

      readonly property var details: root.tileDetails[modelData] || ({ icon: "", title: modelData, subtitle: "" })
      readonly property bool highlighted: tileMouse.containsMouse || root.cursorTileId === modelData
      readonly property bool active: modelData === "speed" && root.speedTestRunning
      readonly property bool available: !root.unavailableReasons[modelData]

      Layout.fillWidth: true
      Layout.preferredWidth: 1
      implicitHeight: tileRow.implicitHeight + Style.space(18)
      radius: Style.cornerRadius
      color: Util.alpha(active ? Colors.accent : root.foreground, highlighted ? 0.12 : 0.05)
      border.width: 1
      border.color: Util.alpha(active ? Colors.accent : root.foreground, highlighted ? 0.3 : 0.1)

      opacity: available ? 1 : 0.5

      Behavior on color { ColorAnimation { duration: 120 } }

      Row {
        id: tileRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.space(12)
        anchors.rightMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(10)

        Text {
          id: tileIcon
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: tile.details.icon
          color: tile.active ? Colors.accent : root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle * 1.4
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          width: tileRow.width - tileIcon.width - tileRow.spacing
          spacing: Style.space(1)

          Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: tile.details.title
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: tile.details.subtitle
            color: Qt.darker(root.foreground, 1.5)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }

      MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: tile.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onContainsMouseChanged: if (containsMouse) root.tileHovered(tile.modelData)
        onClicked: if (tile.available) root.tileActivated(tile.modelData)
      }
    }
  }
}
