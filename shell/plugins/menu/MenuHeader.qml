import QtQuick
import qs.Commons

Rectangle {
  id: root

  property string filterText: ""
  property string placeholder: ""
  property bool searching: false
  property bool simple: false
  property color foreground: Colors.foreground
  property color tint: Colors.blue
  property string fontFamily: Style.font.family
  property int cornerRadius: Style.cornerRadius

  readonly property real fieldHeight: Style.space(36)
  readonly property color dimmed: Qt.darker(foreground, 1.4)

  implicitHeight: simple ? Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2) : fieldHeight
  height: implicitHeight
  radius: cornerRadius
  color: simple ? "transparent" : Util.alpha(foreground, 0.04)
  border.width: simple ? 0 : 1
  border.color: searching ? tint : Util.alpha(foreground, 0.14)

  Text {
    id: searchGlyph
    visible: !root.simple
    anchors.left: parent.left
    anchors.leftMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: "󰍉"
    color: root.searching ? root.tint : root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.title
  }

  Row {
    anchors.left: root.simple ? parent.left : searchGlyph.right
    anchors.leftMargin: root.simple ? 0 : Style.space(10)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: 0

    Text {
      id: queryText
      width: Math.min(implicitWidth, parent.width - caret.width)
      elide: Text.ElideLeft
      textFormat: Text.PlainText
      text: root.filterText || root.placeholder
      color: root.foreground
      opacity: root.filterText ? 1 : 0.5
      font.family: root.fontFamily
      font.pixelSize: Style.font.heading
    }

    Rectangle {
      id: caret
      visible: !root.simple && root.filterText !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(2)
      height: queryText.implicitHeight * 0.8
      color: root.tint

      SequentialAnimation on opacity {
        running: caret.visible
        loops: Animation.Infinite
        NumberAnimation { to: 0; duration: 530 }
        NumberAnimation { to: 1; duration: 530 }
      }
    }
  }
}
