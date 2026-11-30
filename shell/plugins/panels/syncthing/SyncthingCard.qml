import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "SyncthingModel.js" as SyncthingModel

Card {
  id: root

  property bool opened: false
  property var status: SyncthingModel.emptyStatus()
  property bool busy: false
  property string actionMessage: ""

  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property color stateColor: status.state === "error"
    ? Colors.urgent
    : (status.running ? Colors.accent : dimmed)

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = ["blob-syncthing"].concat(commandArguments)
    actionProcess.running = true
  }

  function openWebUi() {
    Quickshell.execDetached(["blob-syncthing", "open"])
  }

  implicitWidth: Style.spaceReal(300)

  onOpenedChanged: if (opened) refresh()

  Process {
    id: statusProcess
    command: ["blob-syncthing", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.status = SyncthingModel.parseStatus(text)
    }
  }

  Process {
    id: actionProcess
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: function(exitCode) {
      if (exitCode === 0) root.actionMessage = ""
      settleTimer.restart()
    }
  }

  Timer {
    id: settleTimer
    interval: 1500
    onTriggered: {
      root.busy = false
      root.refresh()
    }
  }

  Timer {
    interval: 3000
    running: root.opened
    repeat: true
    onTriggered: root.refresh()
  }

  Item {
    width: parent.width
    height: Math.max(header.implicitHeight, serviceSwitch.implicitHeight)

    CardHeader {
      id: header
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "󰓦"
      title: "Syncthing"
    }

    ToggleSwitch {
      id: serviceSwitch
      visible: root.status.installed
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.status.running
      busy: root.busy
      onToggled: root.send([root.status.running ? "stop" : "start"])
    }
  }

  Column {
    width: parent.width
    spacing: Style.spaceReal(2)

    Row {
      spacing: Style.spaceReal(6)

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Style.spaceReal(7)
        height: width
        radius: width / 2
        color: root.stateColor
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: SyncthingModel.stateLabel(root.status)
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }
    }

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: SyncthingModel.summary(root.status)
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Rectangle {
    visible: root.status.state === "syncing"
    width: parent.width
    height: Style.spaceReal(4)
    radius: height / 2
    color: Util.alpha(Colors.foreground, 0.08)

    Rectangle {
      width: parent.width * Math.min(root.status.percent, 100) / 100
      height: parent.height
      radius: parent.radius
      color: Colors.blue
    }
  }

  Column {
    visible: root.status.running && root.status.folders.length > 0
    width: parent.width
    spacing: Style.spaceReal(2)

    Repeater {
      model: root.status.folders

      SyncthingFolderRow {
        width: parent.width
        onRescanRequested: function(folderId) { root.send(["rescan", folderId]) }
      }
    }
  }

  Flow {
    visible: root.status.running && root.status.devices.length > 0
    width: parent.width
    spacing: Style.spaceReal(4)

    Repeater {
      model: root.status.devices

      Rectangle {
        id: deviceChip

        required property var modelData

        width: deviceText.implicitWidth + Style.spaceReal(12)
        height: deviceText.implicitHeight + Style.spaceReal(4)
        radius: Style.cornerRadius
        color: deviceChip.modelData.connected ? Util.alpha(Colors.blue, 0.15) : Util.alpha(Colors.foreground, 0.05)

        Text {
          id: deviceText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "󰌢  " + deviceChip.modelData.name
          color: deviceChip.modelData.connected ? Colors.blue : root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  Text {
    visible: root.actionMessage !== "" || root.status.error !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.actionMessage || root.status.error
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Row {
    visible: root.status.running
    width: parent.width
    spacing: Style.spaceReal(6)

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "Rescan all"
      iconText: "󰑐"
      fontSize: Style.font.caption
      bordered: true
      onClicked: root.send(["rescan"])
    }

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "Web UI"
      iconText: "󰏌"
      fontSize: Style.font.caption
      bordered: true
      onClicked: root.openWebUi()
    }
  }
}
