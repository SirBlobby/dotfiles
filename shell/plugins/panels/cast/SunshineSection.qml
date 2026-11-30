import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "CastModel.js" as CastModel

Column {
  id: root

  property var store: null

  readonly property var status: store.status
  readonly property var sunshine: status.sunshine
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  spacing: Style.space(8)

  Item {
    width: parent.width
    height: Math.max(titleColumn.implicitHeight, sunshineSwitch.implicitHeight)

    Column {
      id: titleColumn
      anchors.left: parent.left
      anchors.right: sunshineSwitch.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: "STREAM TO MOONLIGHT  ·  SUNSHINE"
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: CastModel.sunshineText(root.status)
        color: root.sunshine.streaming ? Colors.blue : Qt.darker(Colors.foreground, 1.2)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }

    ToggleSwitch {
      id: sunshineSwitch
      visible: root.sunshine.installed
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.sunshine.running
      busy: root.store.busy
      onToggled: root.store.send(["sunshine", root.sunshine.running ? "off" : "on"])
    }
  }

  Text {
    visible: root.sunshine.installed
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Lowest delay. Open Moonlight on the TV, pick this PC, and enter the PIN it shows under Pair a device."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Button {
    visible: root.sunshine.installed && root.sunshine.running
    width: parent.width
    iconText: ""
    text: "Pair a device"
    fontSize: Style.font.bodySmall
    bordered: true
    onClicked: Quickshell.execDetached(["xdg-open", root.sunshine.webUrl])
  }
}
