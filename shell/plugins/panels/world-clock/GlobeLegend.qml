import QtQuick
import qs.Commons
import "Model.js" as Model

Row {
  id: root

  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property var statusColors: ({})

  readonly property var entries: [
    { status: Model.CALL_GOOD, label: "Good to call" },
    { status: Model.CALL_MAYBE, label: "Maybe text" },
    { status: Model.CALL_ASLEEP, label: "Asleep" }
  ]

  spacing: Style.space(18)

  Repeater {
    model: root.entries

    Row {
      required property var modelData
      spacing: Style.space(6)

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(8)
        height: width
        radius: width / 2
        color: root.statusColors[modelData.status] || Colors.muted
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: modelData.label
        color: Qt.darker(root.foreground, 1.4)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
