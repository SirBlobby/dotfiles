import QtQuick
import qs.Commons
import qs.Ui
import "TrafficModel.js" as TrafficModel

Column {
  id: root

  property var store: null
  property var blocked: []
  property bool firewallEnabled: false
  property double nowMs: Date.now()
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property int maximumRows: 8

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var blockedAddresses: store ? (store.firewall.blockedAddresses || []) : []

  spacing: Style.space(6)

  PanelSectionHeader {
    text: "RECENTLY BLOCKED"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Text {
    visible: root.blocked.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.firewallEnabled
      ? "Nothing blocked in the last 6 hours."
      : "The firewall is off, so nothing is being blocked."
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    font.italic: true
  }

  Repeater {
    model: root.blocked.slice(0, root.maximumRows)

    Item {
      id: blockedRow

      required property var modelData

      width: root.width
      height: blockedText.implicitHeight + Style.space(6)

      Text {
        id: blockedText
        anchors.left: parent.left
        anchors.right: blockedMeta.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideMiddle
        textFormat: Text.PlainText
        text: (blockedRow.modelData.direction === "out" ? "↑ " : "↓ ")
          + "✕ " + blockedRow.modelData.address
          + (blockedRow.modelData.port ? ":" + blockedRow.modelData.port : "")
          + (blockedRow.modelData.service ? " (" + blockedRow.modelData.service + ")" : "")
        color: Colors.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: blockedMeta
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "×" + blockedRow.modelData.count + "   " + TrafficModel.timeAgo(blockedRow.modelData.last, root.nowMs)
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }

  PanelSectionHeader {
    visible: root.blockedAddresses.length > 0
    topPadding: Style.space(6)
    text: "YOUR BLOCK RULES"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Repeater {
    model: root.blockedAddresses

    Item {
      id: ruleRow

      required property string modelData

      width: root.width
      height: Math.max(ruleText.implicitHeight, unblockButton.implicitHeight)

      Text {
        id: ruleText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "✕ " + ruleRow.modelData
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }

      Button {
        id: unblockButton
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: "Unblock"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        bordered: true
        enabled: !root.store.busy
        onClicked: root.store.unblockAddress(ruleRow.modelData)
      }
    }
  }
}
