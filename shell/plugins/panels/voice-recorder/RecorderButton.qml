import QtQuick
import qs.Commons

Rectangle {
  id: root

  property string icon: ""
  property string text: ""
  property bool filled: false
  property bool active: false
  property color tint: Colors.blue

  signal clicked()

  implicitHeight: label.implicitHeight + Style.spaceReal(14)
  radius: Style.cornerRadius
  color: {
    if (root.filled) return Util.alpha(root.tint, buttonMouse.containsMouse ? 0.3 : 0.2)
    if (root.active) return Util.alpha(root.tint, 0.15)
    return buttonMouse.containsMouse ? Util.alpha(Colors.foreground, 0.06) : "transparent"
  }
  border.width: root.filled ? 0 : 1
  border.color: root.active ? root.tint : Util.alpha(Colors.foreground, 0.25)

  Text {
    id: label
    anchors.centerIn: parent
    width: Math.min(implicitWidth, parent.width - Style.spaceReal(8))
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: (root.icon ? root.icon + "  " : "") + root.text
    color: root.filled || root.active ? root.tint : Colors.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    font.bold: root.filled
  }

  MouseArea {
    id: buttonMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
