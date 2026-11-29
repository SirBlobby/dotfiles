import QtQuick
import qs.Commons

Flow {
  id: root

  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property var hints: [
    { key: "t", action: "12/24 hours" },
    { key: "Alt+T", action: "°F/°C" },
    { key: "/", action: "search" },
    { key: "j k", action: "pick a city" },
    { key: "Enter", action: "I am here" },
    { key: "p", action: "people" },
    { key: "x", action: "remove" },
    { key: "h l", action: "spin globe" },
    { key: "[ ]", action: "shift time" },
    { key: "0", action: "back to now" }
  ]

  spacing: Style.space(16)

  Repeater {
    model: root.hints

    Row {
      required property var modelData
      spacing: Style.space(6)

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: keyText.implicitWidth + Style.space(10)
        height: keyText.implicitHeight + Style.space(4)
        radius: Math.min(4, Style.cornerRadius)
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)

        Text {
          id: keyText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: modelData.key
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
        }
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: modelData.action
        color: Qt.darker(root.foreground, 1.5)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
