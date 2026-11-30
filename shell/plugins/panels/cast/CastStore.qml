import QtQuick
import Quickshell
import Quickshell.Io
import "CastModel.js" as CastModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: CastModel.emptyStatus()
  property bool loaded: false
  property bool busy: false
  property bool searching: false
  property string actionMessage: ""

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = ["blob-cast"].concat(commandArguments)
    actionProcess.running = true
  }

  function searchDevices() {
    if (devicesProcess.running) return
    root.searching = true
    devicesProcess.running = true
  }

  function launch(commandArguments) {
    Quickshell.execDetached(["blob-cast"].concat(commandArguments))
    refreshSoon.restart()
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-cast", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = CastModel.parseStatus(text)
        if (parsed) root.status = parsed
        root.loaded = true
      }
    }
  }

  Process {
    id: devicesProcess
    command: ["blob-cast", "devices"]
    onExited: {
      root.searching = false
      root.refresh()
    }
  }

  Process {
    id: actionProcess
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: function(exitCode) {
      root.busy = false
      if (exitCode === 0) root.actionMessage = ""
      refreshSoon.restart()
    }
  }

  Timer {
    id: refreshSoon
    interval: 1200
    onTriggered: root.refresh()
  }

  Timer {
    interval: 3000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
