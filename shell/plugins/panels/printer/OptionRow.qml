import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  property string title: ""
  property var options: []
  property string value: ""

  signal picked(string value)

  implicitHeight: Math.max(titleText.implicitHeight, group.implicitHeight)

  Text {
    id: titleText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: root.title
    color: Qt.darker(Colors.foreground, 1.3)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  ButtonGroup {
    id: group
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    options: root.options
    value: root.value
    fontSize: Style.font.caption
    onChanged: function(value) { root.picked(value) }
  }
}
