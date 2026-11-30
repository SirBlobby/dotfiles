import QtQuick
import qs.Commons
import qs.Ui
import "CastModel.js" as CastModel

Column {
  id: root

  property var store: null

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  spacing: Style.space(6)

  Item {
    width: parent.width
    height: sectionTitle.implicitHeight

    Text {
      id: sectionTitle
      textFormat: Text.PlainText
      text: "SHARING YOUR SCREEN NOW"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }

    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: String(CastModel.shareCount(root.status))
      color: CastModel.shareCount(root.status) > 0 ? Colors.urgent : root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
    }
  }

  Text {
    visible: CastModel.shareCount(root.status) === 0
    textFormat: Text.PlainText
    text: "Nothing is capturing your screen"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.status.shares

    Rectangle {
      id: shareRow

      required property var modelData

      width: parent.width
      height: shareName.implicitHeight + Style.space(10)
      radius: Style.cornerRadius
      color: Util.alpha(Colors.urgent, 0.1)

      Text {
        id: shareIcon
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: ""
        color: Colors.urgent
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: shareName
        anchors.left: shareIcon.right
        anchors.leftMargin: Style.space(10)
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: shareRow.modelData.app
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  Rectangle {
    visible: root.status.recording
    width: parent.width
    height: recordingText.implicitHeight + Style.space(10)
    radius: Style.cornerRadius
    color: Util.alpha(Colors.urgent, 0.1)

    Text {
      id: recordingText
      anchors.left: parent.left
      anchors.leftMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "   Screen recording"
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }
}
