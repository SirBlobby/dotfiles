import QtQuick
import qs.Commons
import qs.Ui
import "TimersModel.js" as TimersModel

Column {
  id: root

  property var store: null

  readonly property var timers: store.status.timers
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: durationField.activeFocus || labelField.activeFocus

  function startCustom() {
    var duration = durationField.text.trim()
    if (duration === "") return
    var command = ["timer", "start", duration]
    var label = labelField.text.trim()
    if (label !== "") command.push(label)
    root.store.send(command)
    durationField.text = ""
    labelField.text = ""
  }

  spacing: Style.space(10)

  Repeater {
    model: root.timers

    Rectangle {
      id: timerRow

      required property var modelData

      readonly property real secondsLeft: TimersModel.timerSeconds(modelData, root.store.nowMs)
      readonly property bool done: modelData.state === "done"

      width: parent.width
      height: timerColumn.implicitHeight + Style.space(20)
      radius: Style.cardRadius
      color: done ? Util.alpha(Colors.urgent, 0.12) : Util.alpha(Colors.foreground, 0.06)

      Column {
        id: timerColumn
        anchors.centerIn: parent
        width: parent.width - Style.space(24)
        spacing: Style.space(8)

        Item {
          width: parent.width
          height: Math.max(remainingText.implicitHeight, controls.implicitHeight)

          Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            Text {
              id: remainingText
              textFormat: Text.PlainText
              text: timerRow.done ? "Done" : TimersModel.clock(Math.ceil(timerRow.secondsLeft))
              color: timerRow.done ? Colors.urgent : (timerRow.modelData.state === "paused" ? root.dimmed : Colors.foreground)
              font.family: Style.font.family
              font.pixelSize: Style.font.display * 1.3
              font.bold: true
            }

            Text {
              textFormat: Text.PlainText
              text: [TimersModel.clock(timerRow.modelData.duration) + " timer", timerRow.modelData.label].filter(function(part) { return part }).join("  ·  ")
              color: root.dimmed
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
            }
          }

          Row {
            id: controls
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(6)

            Button {
              text: "+1 min"
              fontSize: Style.font.caption
              bordered: true
              onClicked: root.store.send(["timer", "extend", timerRow.modelData.id])
            }

            Button {
              visible: !timerRow.done
              iconText: timerRow.modelData.state === "running" ? "" : ""
              text: ""
              fontSize: Style.font.caption
              bordered: true
              onClicked: root.store.send(["timer", timerRow.modelData.state === "running" ? "pause" : "resume", timerRow.modelData.id])
            }

            Button {
              iconText: ""
              text: ""
              fontSize: Style.font.caption
              bordered: true
              onClicked: root.store.send(["timer", "cancel", timerRow.modelData.id])
            }
          }
        }

        Rectangle {
          width: parent.width
          height: Style.space(4)
          radius: height / 2
          color: Util.alpha(Colors.foreground, 0.08)

          Rectangle {
            width: parent.width * (timerRow.done ? 1 : 1 - timerRow.secondsLeft / Math.max(1, timerRow.modelData.duration))
            height: parent.height
            radius: parent.radius
            color: timerRow.done ? Colors.urgent : Colors.blue
          }
        }
      }
    }
  }

  Text {
    textFormat: Text.PlainText
    text: "QUICK START"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Grid {
    width: parent.width
    columns: 4
    columnSpacing: Style.space(6)
    rowSpacing: Style.space(6)

    Repeater {
      model: TimersModel.PRESETS

      Button {
        required property var modelData

        width: (parent.width - parent.columnSpacing * 3) / 4
        text: modelData.label
        fontSize: Style.font.bodySmall
        bordered: true
        onClicked: root.store.send(["timer", "start", modelData.value])
      }
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: durationField
      width: Style.space(120)
      placeholderText: "1h 20m"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.startCustom()
    }

    TextField {
      id: labelField
      width: parent.width - durationField.width - startButton.width - parent.spacing * 2
      placeholderText: "Label (optional)"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.startCustom()
    }

    Button {
      id: startButton
      text: "Start"
      iconText: ""
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.startCustom()
    }
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Durations like 90s, 5m, 1h 30m or 10:00. Timers keep running when the shell restarts."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
