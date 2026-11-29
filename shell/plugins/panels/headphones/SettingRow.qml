import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  property string title: ""
  property string detail: ""
  property bool checked: false
  property bool showsSwitch: true
  property bool available: true
  property var options: []
  property string value: ""
  property real controlWidth: Style.space(190)
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  signal toggled()
  signal picked(string value)

  implicitHeight: Math.max(textColumn.implicitHeight, Style.space(34)) + Style.space(8)
  opacity: available ? 1 : 0.45

  Column {
    id: textColumn
    anchors.left: parent.left
    anchors.leftMargin: Style.space(8)
    anchors.right: control.left
    anchors.rightMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.title
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
    }

    Text {
      visible: root.detail !== ""
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.detail
      color: Qt.darker(root.foreground, 1.5)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  Item {
    id: control
    anchors.right: parent.right
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    width: root.options.length > 0 ? root.controlWidth : switchControl.implicitWidth
    height: root.options.length > 0 ? dropdown.implicitHeight : switchControl.implicitHeight

    ToggleSwitch {
      id: switchControl
      visible: root.options.length === 0 && root.showsSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.checked
      interactive: root.available
      onToggled: root.toggled()
    }

    Dropdown {
      id: dropdown
      visible: root.options.length > 0
      width: parent.width
      showLabel: false
      options: root.options
      value: root.value
      fontFamily: root.fontFamily
      onChanged: function(value) { if (root.available) root.picked(value) }
    }
  }
}
