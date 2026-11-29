import QtQuick
import qs.Commons

Column {
  id: root

  property string icon: ""
  property string title: ""
  property string meta: ""
  property string filterText: ""
  property string placeholder: ""
  property bool searching: false
  property bool simple: false
  property color foreground: Colors.foreground
  property color tint: Colors.blue
  property string fontFamily: Style.font.family
  property int cornerRadius: Style.cornerRadius

  readonly property real heroHeight: Style.space(36)
  readonly property real fieldHeight: Style.space(36)
  readonly property color dimmed: Qt.darker(foreground, 1.4)

  spacing: Style.space(12)

  Item {
    visible: !root.simple
    width: parent.width
    height: root.heroHeight

    Rectangle {
      id: heroTile
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: root.heroHeight
      height: width
      radius: root.cornerRadius
      color: Util.alpha(root.tint, 0.2)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: root.icon
        color: root.tint
        font.family: root.fontFamily
        font.pixelSize: Style.font.heading
      }
    }

    Column {
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(12)
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.title
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.meta.toUpperCase()
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }
  }

  Rectangle {
    width: parent.width
    height: root.simple ? Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2) : root.fieldHeight
    radius: root.cornerRadius
    color: root.simple ? "transparent" : Util.alpha(root.foreground, 0.04)
    border.width: root.simple ? 0 : 1
    border.color: root.searching ? root.tint : Util.alpha(root.foreground, 0.14)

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
}
