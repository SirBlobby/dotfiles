import QtQuick
import qs.Commons
import qs.Ui
import "TimersModel.js" as TimersModel

Column {
  id: root

  property var store: null
  property string tab: "timers"

  signal closeRequested()

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: alarmsTab.editing || timersTab.editing
  readonly property var tabOptions: [
    { value: "alarms", label: "Alarms" },
    { value: "timers", label: "Timers" },
    { value: "stopwatch", label: "Stopwatch" }
  ]

  spacing: Style.space(16)

  Item {
    width: parent.width
    height: Math.max(heroTile.height, heroText.implicitHeight)

    Rectangle {
      id: heroTile
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(44)
      height: width
      radius: Style.cornerRadius
      color: Util.alpha(Colors.blue, 0.2)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "󱎫"
        color: Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: "Alarms and timers"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: (root.status.nextAlarm
          ? "Next alarm " + root.status.nextAlarm.time + "  ·  " + TimersModel.inText(root.status.nextAlarm.inMinutes)
          : "No alarm set").toUpperCase()
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }

    CardIconButton {
      id: closeButton
      anchors.right: parent.right
      anchors.top: parent.top
      icon: ""
      onActivated: root.closeRequested()
    }
  }

  Rectangle {
    visible: root.status.ringing !== null
    width: parent.width
    height: ringingRow.implicitHeight + Style.space(20)
    radius: Style.cardRadius
    color: Util.alpha(Colors.urgent, 0.15)
    border.width: 1
    border.color: Colors.urgent

    Item {
      id: ringingRow
      anchors.centerIn: parent
      width: parent.width - Style.space(20)
      implicitHeight: Math.max(ringingText.implicitHeight, ringingButtons.implicitHeight)

      Column {
        id: ringingText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        Text {
          textFormat: Text.PlainText
          text: root.status.ringing ? root.status.ringing.title : ""
          color: Colors.urgent
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Text {
          visible: text !== ""
          textFormat: Text.PlainText
          text: root.status.ringing ? root.status.ringing.label : ""
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Row {
        id: ringingButtons
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Button {
          visible: root.status.ringing !== null && root.status.ringing.kind === "alarm"
          text: "Snooze"
          fontSize: Style.font.bodySmall
          bordered: true
          onClicked: root.store.send(["snooze"])
        }

        Button {
          text: "Stop"
          fontSize: Style.font.bodySmall
          bordered: true
          selected: true
          onClicked: root.store.send(["stop-ring"])
        }
      }
    }
  }

  ButtonGroup {
    anchors.horizontalCenter: parent.horizontalCenter
    options: root.tabOptions
    value: root.tab
    fontSize: Style.font.bodySmall
    onChanged: function(value) { root.tab = value }
  }

  Text {
    visible: root.store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  AlarmsTab {
    id: alarmsTab
    visible: root.tab === "alarms"
    width: parent.width
    store: root.store
  }

  TimersTab {
    id: timersTab
    visible: root.tab === "timers"
    width: parent.width
    store: root.store
  }

  StopwatchTab {
    visible: root.tab === "stopwatch"
    width: parent.width
    store: root.store
  }
}
