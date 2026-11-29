import QtQuick
import qs.Commons

Rectangle {
  id: root

  property string app: ""
  property string summary: ""
  property string body: ""
  property string glyph: ""
  property string timeText: ""
  property int count: 1
  property bool critical: false
  signal dismissRequested()

  readonly property color badgeColor: critical ? Colors.urgent : Colors.accent
  readonly property string badgeText: glyph !== "" ? glyph : (app.length > 0 ? app.charAt(0).toUpperCase() : "")

  radius: Style.cardRadius
  color: hover.hovered
    ? Util.alpha(Colors.foreground, 0.07)
    : Util.alpha(Colors.foreground, 0.035)
  border.width: 1
  border.color: critical
    ? Util.alpha(Colors.urgent, 0.6)
    : Util.alpha(Colors.foreground, hover.hovered ? 0.14 : 0.07)
  implicitHeight: Math.max(badge.height, layout.implicitHeight) + Style.spaceReal(24)

  Behavior on color { ColorAnimation { duration: 120 } }

  HoverHandler {
    id: hover
  }

  Rectangle {
    id: badge
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.leftMargin: Style.spaceReal(12)
    anchors.topMargin: Style.spaceReal(12)
    width: Style.spaceReal(34)
    height: width
    radius: width / 2
    color: Util.alpha(root.badgeColor, 0.16)

    Text {
      anchors.centerIn: parent
      text: root.badgeText
      textFormat: Text.PlainText
      color: root.badgeColor
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
  }

  Column {
    id: layout
    anchors.left: badge.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.leftMargin: Style.spaceReal(12)
    anchors.rightMargin: Style.spaceReal(12)
    anchors.topMargin: Style.spaceReal(12)
    spacing: Style.spaceReal(3)

    Item {
      width: parent.width
      implicitHeight: Math.max(appText.implicitHeight, closeButton.implicitHeight)

      Row {
        anchors.left: parent.left
        anchors.right: metaRow.left
        anchors.rightMargin: Style.spaceReal(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spaceReal(6)
        clip: true

        Text {
          id: appText
          text: (root.app.length > 0 ? root.app : "Notification").toUpperCase()
          textFormat: Text.PlainText
          color: Util.alpha(Colors.foreground, 0.55)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 1
        }

        Rectangle {
          visible: root.count > 1
          anchors.verticalCenter: parent.verticalCenter
          width: countText.implicitWidth + Style.spaceReal(10)
          height: countText.implicitHeight + Style.spaceReal(2)
          radius: height / 2
          color: Util.alpha(Colors.accent, 0.18)

          Text {
            id: countText
            anchors.centerIn: parent
            text: "×" + root.count
            textFormat: Text.PlainText
            color: Colors.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }

      Row {
        id: metaRow
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spaceReal(8)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: !hover.hovered && root.timeText !== ""
          text: root.timeText
          textFormat: Text.PlainText
          color: Util.alpha(Colors.foreground, 0.45)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        Text {
          id: closeButton
          anchors.verticalCenter: parent.verticalCenter
          visible: hover.hovered
          text: ""
          textFormat: Text.PlainText
          color: closeHover.hovered ? Colors.urgent : Util.alpha(Colors.foreground, 0.6)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall

          HoverHandler {
            id: closeHover
            cursorShape: Qt.PointingHandCursor
          }

          TapHandler {
            onTapped: root.dismissRequested()
          }
        }
      }
    }

    Text {
      width: parent.width
      visible: root.summary.length > 0
      text: root.summary
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }

    Text {
      width: parent.width
      visible: root.body.length > 0
      text: root.body
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      maximumLineCount: 4
      elide: Text.ElideRight
      color: Util.alpha(Colors.foreground, 0.7)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }
}
