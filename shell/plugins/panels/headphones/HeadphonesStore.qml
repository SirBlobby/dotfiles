import QtQuick
import Quickshell
import Quickshell.Io
import "HeadphonesModel.js" as HeadphonesModel

Item {
  id: root
  visible: false

  property bool active: false
  property var info: HeadphonesModel.emptyState()
  property string lastError: ""

  readonly property bool connected: info.connected === true
  readonly property bool present: connected || (info.name || "") !== ""
  readonly property bool daemonRunning: info.daemon === true

  function startDaemon() {
    Quickshell.execDetached(["uwsm-app", "--", "blob-headphones", "daemon"])
    restartTimer.restart()
  }

  function set(key, value) {
    var command = ["blob-headphones"]
    if (key === "hold") command.push(value ? "hold" : "release")
    else if (key === "logging") command = command.concat(["logging", String(value)])
    else command = command.concat(["set", key, typeof value === "boolean" ? (value ? "on" : "off") : String(value)])
    var process = actionComponent.createObject(root, { command: command })
    process.running = true
  }

  onActiveChanged: if (active && !watchProcess.running) watchProcess.running = true

  Process {
    id: watchProcess
    command: ["blob-headphones", "watch"]
    stdout: SplitParser {
      onRead: function(line) {
        var parsed = HeadphonesModel.parseState(line)
        if (parsed) root.info = parsed
      }
    }
    onExited: if (root.active) restartTimer.restart()
  }

  Timer {
    id: restartTimer
    interval: 3000
    onTriggered: if (root.active && !watchProcess.running) watchProcess.running = true
  }

  Component {
    id: actionComponent

    Process {
      id: actionProcess
      stderr: StdioCollector {
        onStreamFinished: root.lastError = text.trim()
      }
      onExited: actionProcess.destroy()
    }
  }
}
