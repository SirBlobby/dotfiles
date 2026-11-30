import QtQuick
import qs.Commons
import qs.Ui
import "TimersModel.js" as TimersModel

Column {
  id: root

  property var store: null

  readonly property var watch: store.status.stopwatch
  readonly property real elapsed: TimersModel.stopwatchElapsed(watch, store.nowMs)
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  spacing: Style.space(14)

  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    textFormat: Text.PlainText
    text: TimersModel.stopwatchText(root.elapsed)
    color: root.watch.running ? Colors.foreground : (root.elapsed > 0 ? Colors.blue : root.dimmed)
    font.family: Style.font.family
    font.pixelSize: Style.font.display * 2.2
    font.bold: true
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      iconText: root.watch.running ? "" : ""
      text: root.watch.running ? "Pause" : (root.elapsed > 0 ? "Resume" : "Start")
      fontSize: Style.font.bodySmall
      bordered: true
      selected: root.watch.running
      onClicked: root.store.send(["stopwatch", root.watch.running ? "pause" : "start"])
    }

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      iconText: ""
      text: "Lap"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send(["stopwatch", "lap"])
    }

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      iconText: ""
      text: "Reset"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send(["stopwatch", "reset"])
    }
  }

  Column {
    visible: root.watch.laps.length > 0
    width: parent.width
    spacing: Style.space(2)

    Repeater {
      model: root.watch.laps.slice().reverse()

      Item {
        id: lapRow

        required property var modelData
        required property int index

        readonly property int lapNumber: root.watch.laps.length - index
        readonly property real previous: lapNumber > 1 ? root.watch.laps[lapNumber - 2] : 0

        width: parent.width
        height: lapLabel.implicitHeight + Style.space(8)

        Text {
          id: lapLabel
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "Lap " + lapRow.lapNumber
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "+" + TimersModel.stopwatchText(lapRow.modelData - lapRow.previous)
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: TimersModel.stopwatchText(lapRow.modelData)
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
}
