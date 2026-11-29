import QtQuick
import qs.Commons
import "SyncthingModel.js" as SyncthingModel

Rectangle {
  id: root

  required property var modelData

  signal rescanRequested(string folderId)

  readonly property bool hasErrors: modelData.errors > 0 || modelData.state === "error"
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  height: folderName.implicitHeight + Style.spaceReal(8)
  radius: Style.cornerRadius
  color: rowMouse.containsMouse ? Util.alpha(Colors.foreground, 0.08) : Util.alpha(Colors.foreground, 0.04)

  Text {
    id: folderIcon
    anchors.left: parent.left
    anchors.leftMargin: Style.spaceReal(6)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: SyncthingModel.folderIcon(root.modelData)
    color: root.hasErrors ? Colors.urgent : Colors.blue
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Text {
    id: folderName
    anchors.left: folderIcon.right
    anchors.leftMargin: Style.spaceReal(6)
    anchors.right: folderState.left
    anchors.rightMargin: Style.spaceReal(6)
    anchors.verticalCenter: parent.verticalCenter
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: root.modelData.label
    color: Colors.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    id: folderState
    anchors.right: parent.right
    anchors.rightMargin: Style.spaceReal(6)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: rowMouse.containsMouse ? "rescan" : SyncthingModel.folderState(root.modelData)
    color: rowMouse.containsMouse ? Colors.accent : (root.hasErrors ? Colors.urgent : root.dimmed)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  MouseArea {
    id: rowMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.rescanRequested(root.modelData.id)
  }
}
