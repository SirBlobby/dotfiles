import QtQuick
import qs.Commons
import "RecorderModel.js" as RecorderModel

Column {
  id: root

  property var status: null

  signal toggleRequested()

  readonly property var clean: status ? status.clean : null
  readonly property bool available: clean !== null && clean.available
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  spacing: Style.spaceReal(4)

  Item {
    width: parent.width
    height: Math.max(titleColumn.implicitHeight, toggleButton.implicitHeight)

    Column {
      id: titleColumn
      anchors.left: parent.left
      anchors.right: toggleButton.left
      anchors.rightMargin: Style.spaceReal(8)
      anchors.verticalCenter: parent.verticalCenter

      Text {
        textFormat: Text.PlainText
        text: "Clean microphone"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        textFormat: Text.PlainText
        text: !root.available ? "Unavailable" : (root.clean.active ? "On" : "Off")
        color: root.available && root.clean.active ? Colors.blue : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }

    RecorderButton {
      id: toggleButton
      visible: root.available
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: Style.spaceReal(84)
      active: root.available && root.clean.active
      text: active ? "Disable" : "Enable"
      onClicked: root.toggleRequested()
    }
  }

  Text {
    visible: root.available
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: root.status ? RecorderModel.cleanDetail(root.status) : ""
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.available
      ? "Enable makes " + root.clean.description + " your default input, so call apps and OBS use it."
      : "Install noise-suppression-for-voice or HushMic to get a noise suppressed input."
    color: Qt.darker(Colors.foreground, 2)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
