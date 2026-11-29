import QtQuick
import qs.Commons
import qs.Ui
import "TrafficModel.js" as TrafficModel

Column {
  id: root

  property var store: null
  property var connections: []
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property real listHeight: Style.space(360)

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property bool canBlock: !!store && store.firewall.installed
  readonly property var sorted: connections.slice().sort(function(first, second) {
    return (second.upload + second.download) - (first.upload + first.download) || first.app.localeCompare(second.app)
  })

  spacing: Style.space(6)

  Item {
    width: parent.width
    height: header.implicitHeight

    PanelSectionHeader {
      id: header
      anchors.left: parent.left
      text: "CONNECTIONS"
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: header.verticalCenter
      textFormat: Text.PlainText
      text: String(root.connections.length)
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  ListView {
    width: parent.width
    height: Math.min(contentHeight, root.listHeight)
    clip: true
    spacing: Style.space(2)
    boundsBehavior: Flickable.StopAtBounds
    model: root.sorted

    delegate: Rectangle {
      id: connectionRow

      required property var modelData

      readonly property bool blocked: root.store ? root.store.isBlocked(modelData.remoteAddress) : false
      readonly property string place: TrafficModel.placeLabel(modelData)

      width: ListView.view.width
      height: rowColumn.implicitHeight + Style.space(10)
      radius: Style.cornerRadius
      color: rowHover.hovered ? Util.alpha(root.foreground, 0.06) : "transparent"

      HoverHandler {
        id: rowHover
      }

      Column {
        id: rowColumn
        anchors.left: parent.left
        anchors.right: actionButton.left
        anchors.leftMargin: Style.space(8)
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(1)

        Item {
          width: parent.width
          height: endpointText.implicitHeight

          Text {
            id: endpointText
            anchors.left: parent.left
            anchors.right: rateText.left
            anchors.rightMargin: Style.space(8)
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            text: connectionRow.modelData.app + "  →  " + TrafficModel.endpointLabel(connectionRow.modelData)
            color: connectionRow.blocked ? Colors.urgent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }

          Text {
            id: rateText
            anchors.right: parent.right
            textFormat: Text.PlainText
            text: connectionRow.modelData.upload + connectionRow.modelData.download > 0
              ? "↑ " + TrafficModel.formatRate(connectionRow.modelData.upload) + "  ↓ " + TrafficModel.formatRate(connectionRow.modelData.download)
              : connectionRow.modelData.protocol.toUpperCase()
            color: root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: [connectionRow.place, connectionRow.modelData.organization || "", connectionRow.modelData.state === "ESTAB" ? "" : connectionRow.modelData.state]
            .filter(function(part) { return part !== "" }).join("  ·  ")
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Button {
        id: actionButton
        anchors.right: parent.right
        anchors.rightMargin: Style.space(4)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.canBlock && (rowHover.hovered || connectionRow.blocked) && connectionRow.modelData.country !== "Local network"
        text: connectionRow.blocked ? "Unblock" : "Block"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        bordered: true
        enabled: !root.store.busy
        onClicked: {
          if (connectionRow.blocked) root.store.unblockAddress(connectionRow.modelData.remoteAddress)
          else root.store.blockAddress(connectionRow.modelData.remoteAddress)
        }
      }
    }
  }
}
