import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui
import "GameModel.js" as GameModel

Card {
  id: root

  property bool opened: false
  property var status: GameModel.emptyStatus()
  property bool busy: false

  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool usingController: status.controllers.length > 0

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function toggleGameMode() {
    if (root.busy) return
    root.busy = true
    modeProcess.command = ["blob-games-mode", root.status.gameMode ? "off" : "on"]
    modeProcess.running = true
  }

  implicitWidth: Style.spaceReal(300)

  onOpenedChanged: if (opened) refresh()

  Process {
    id: statusProcess
    command: ["blob-games-mode", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.status = GameModel.parseStatus(text)
    }
  }

  Process {
    id: modeProcess
    onExited: {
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
    height: Math.max(header.implicitHeight, modeSwitch.implicitHeight)

    CardHeader {
      id: header
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "󰊗"
      title: "Game"
    }

    ToggleSwitch {
      id: modeSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.status.gameMode
      busy: root.busy
      onToggled: root.toggleGameMode()
    }
  }

  Row {
    width: parent.width
    spacing: Style.spaceReal(10)

    Text {
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.usingController ? "󰊴" : "󰌌"
      color: Colors.blue
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - Style.spaceReal(30)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: GameModel.inputTitle(root.status)
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: GameModel.deskSummary(root.status)
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  Repeater {
    model: root.status.controllers

    Rectangle {
      id: controllerRow

      required property var modelData

      width: parent.width
      height: controllerName.implicitHeight + Style.spaceReal(8)
      radius: Style.cornerRadius
      color: Util.alpha(Colors.foreground, 0.05)

      Text {
        id: controllerIcon
        anchors.left: parent.left
        anchors.leftMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: GameModel.controllerIcon(controllerRow.modelData.kind)
        color: Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        id: controllerName
        anchors.left: controllerIcon.right
        anchors.leftMargin: Style.spaceReal(6)
        anchors.right: controllerInfo.left
        anchors.rightMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: controllerRow.modelData.name
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Text {
        id: controllerInfo
        anchors.right: parent.right
        anchors.rightMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: [GameModel.batteryText(controllerRow.modelData), GameModel.connectionIcon(controllerRow.modelData.connection)]
          .filter(function(part) { return part !== "" }).join(" ")
        color: (controllerRow.modelData.battery || 100) <= 20 ? Colors.urgent : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  Flow {
    visible: root.status.gameMode
    width: parent.width
    spacing: Style.spaceReal(4)

    Repeater {
      model: GameModel.gameModeParts(root.status)

      Rectangle {
        required property string modelData

        width: partText.implicitWidth + Style.spaceReal(10)
        height: partText.implicitHeight + Style.spaceReal(4)
        radius: Style.cornerRadius
        color: Util.alpha(Colors.blue, 0.15)

        Text {
          id: partText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: modelData
          color: Colors.blue
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  Text {
    visible: !root.status.gameMode
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Game mode silences notifications, keeps the screen awake, and turns off effects."
    color: Qt.darker(Colors.foreground, 2)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
