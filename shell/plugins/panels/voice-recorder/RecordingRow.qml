import QtQuick
import qs.Commons
import qs.Ui
import "RecorderModel.js" as RecorderModel

Rectangle {
  id: root

  required property var modelData
  property string playing: ""
  property bool confirmingDelete: false

  signal playRequested(string which)
  signal deleteRequested()

  readonly property bool hasCleaned: modelData.cleanedFile !== ""
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  height: Math.max(textColumn.implicitHeight, buttonRow.implicitHeight) + Style.space(12)
  radius: Style.cornerRadius
  color: root.playing !== "" ? Util.alpha(Colors.blue, 0.1) : (rowHover.hovered ? Util.alpha(Colors.foreground, 0.06) : Util.alpha(Colors.foreground, 0.03))

  HoverHandler {
    id: rowHover
    onHoveredChanged: if (!hovered) root.confirmingDelete = false
  }

  Column {
    id: textColumn
    anchors.left: parent.left
    anchors.leftMargin: Style.space(10)
    anchors.right: buttonRow.left
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: RecorderModel.recordingTitle(root.modelData)
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
    }

    Text {
      width: parent.width
      elide: Text.ElideMiddle
      textFormat: Text.PlainText
      text: RecorderModel.clock(root.modelData.seconds) + "  ·  " + root.modelData.name
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Row {
    id: buttonRow
    anchors.right: parent.right
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(4)

    RecorderButton {
      width: Style.space(96)
      active: root.playing === "original"
      icon: active ? "󰓛" : "󰐊"
      text: "Original"
      onClicked: root.playRequested("original")
    }

    RecorderButton {
      visible: root.hasCleaned
      width: Style.space(96)
      active: root.playing === "cleaned"
      icon: active ? "󰓛" : "󰐊"
      text: "Cleaned"
      onClicked: root.playRequested("cleaned")
    }

    RecorderButton {
      width: root.confirmingDelete ? Style.space(84) : Style.space(36)
      tint: Colors.urgent
      active: root.confirmingDelete
      icon: "󰆴"
      text: root.confirmingDelete ? "Delete" : ""
      onClicked: {
        if (root.confirmingDelete) root.deleteRequested()
        root.confirmingDelete = !root.confirmingDelete
      }
    }
  }
}
