import QtQuick
import qs.Commons

Rectangle {
  id: root

  property var home: null
  property string time: ""
  property string date: ""
  property string temperature: ""
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property var statusColors: ({})

  readonly property color dimmed: Qt.darker(foreground, 1.4)
  readonly property bool hasHome: home !== null
  readonly property string timeDigits: time.replace(/\s*(AM|PM)$/, "")
  readonly property string meridiem: /(AM|PM)$/.test(time) ? time.slice(-2) : ""

  implicitHeight: content.implicitHeight + Style.space(28)
  radius: Style.cornerRadius
  color: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.04)
  border.width: 1
  border.color: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.08)

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(20)
    anchors.rightMargin: Style.space(20)
    spacing: Style.space(6)

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.hasHome
        ? "󰋜  YOU ARE IN " + root.home.name.toUpperCase()
        : "TAP A CITY ON THE GLOBE TO SET WHERE YOU ARE"
      color: root.hasHome ? Colors.accent : root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      font.bold: true
      font.letterSpacing: 1.2
    }

    Row {
      spacing: Style.space(10)

      Text {
        id: timeText
        textFormat: Text.PlainText
        text: root.timeDigits
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: 64
        font.bold: true
      }

      Text {
        visible: root.meridiem !== ""
        anchors.baseline: timeText.baseline
        textFormat: Text.PlainText
        text: root.meridiem
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
        font.bold: true
      }
    }

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: [root.date, root.temperature, root.hasHome ? root.home.abbreviation : ""]
        .filter(function(part) { return part !== "" }).join("   ·   ")
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
    }

    Item {
      visible: root.hasHome
      width: parent.width
      height: visible ? strip.height + Style.space(14) : 0

      CallWindowStrip {
        id: strip
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        currentHour: root.hasHome ? root.home.hour : -1
        foreground: root.foreground
        statusColors: root.statusColors
      }
    }
  }
}
