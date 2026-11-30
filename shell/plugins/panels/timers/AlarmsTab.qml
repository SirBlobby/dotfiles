import QtQuick
import qs.Commons
import qs.Ui
import "TimersModel.js" as TimersModel

Column {
  id: root

  property var store: null
  property var newDays: []

  readonly property var alarms: store.status.alarms
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: timeField.activeFocus || labelField.activeFocus

  function toggleDay(day) {
    var days = root.newDays.slice()
    var index = days.indexOf(day)
    if (index === -1) days.push(day)
    else days.splice(index, 1)
    root.newDays = days
  }

  function addAlarm() {
    var time = timeField.text.trim()
    if (!TimersModel.validTime(time)) {
      root.store.actionMessage = "Type the time like 07:30"
      return
    }
    var command = ["alarm", "add", time, TimersModel.daysArgument(root.newDays)]
    var label = labelField.text.trim()
    if (label !== "") command.push(label)
    root.store.send(command)
    timeField.text = ""
    labelField.text = ""
    root.newDays = []
  }

  spacing: Style.space(10)

  Text {
    visible: root.alarms.length === 0
    textFormat: Text.PlainText
    text: "No alarms yet"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.alarms

    Rectangle {
      id: alarmRow

      required property var modelData

      width: parent.width
      height: alarmText.implicitHeight + Style.space(16)
      radius: Style.cardRadius
      color: Util.alpha(Colors.foreground, alarmRow.modelData.enabled ? 0.06 : 0.02)

      Column {
        id: alarmText
        anchors.left: parent.left
        anchors.leftMargin: Style.space(12)
        anchors.right: alarmSwitch.left
        anchors.rightMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          textFormat: Text.PlainText
          text: alarmRow.modelData.time
          color: alarmRow.modelData.enabled ? Colors.foreground : root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.display
          font.bold: true
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: [TimersModel.daysText(alarmRow.modelData.days), alarmRow.modelData.label].filter(function(part) { return part }).join("  ·  ")
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      ToggleSwitch {
        id: alarmSwitch
        anchors.right: removeButton.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        checked: alarmRow.modelData.enabled
        onToggled: root.store.send(["alarm", "toggle", alarmRow.modelData.id])
      }

      CardIconButton {
        id: removeButton
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        icon: ""
        onActivated: root.store.send(["alarm", "remove", alarmRow.modelData.id])
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  Text {
    textFormat: Text.PlainText
    text: "NEW ALARM"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: timeField
      width: Style.space(90)
      placeholderText: "07:30"
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      onAccepted: root.addAlarm()
    }

    TextField {
      id: labelField
      width: parent.width - timeField.width - addButton.width - parent.spacing * 2
      placeholderText: "Label (optional)"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.addAlarm()
    }

    Button {
      id: addButton
      text: "Add"
      iconText: ""
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.addAlarm()
    }
  }

  Row {
    spacing: Style.space(6)

    Repeater {
      model: 7

      Button {
        required property int index

        width: Style.space(34)
        text: TimersModel.DAY_LETTERS[index]
        fontSize: Style.font.bodySmall
        bordered: true
        selected: root.newDays.indexOf(index) !== -1
        onClicked: root.toggleDay(index)
      }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      leftPadding: Style.space(8)
      textFormat: Text.PlainText
      text: TimersModel.daysText(root.newDays)
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
}
