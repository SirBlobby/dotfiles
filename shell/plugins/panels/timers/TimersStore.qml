import QtQuick
import Quickshell.Io
import "TimersModel.js" as TimersModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: TimersModel.emptyStatus()
  property double nowMs: Date.now()
  property string actionMessage: ""

  readonly property bool ticking: status.stopwatch.running || status.timers.some(function(timer) { return timer.state === "running" })

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    if (actionProcess.running) return
    root.actionMessage = ""
    actionProcess.command = ["blob-timers"].concat(commandArguments)
    actionProcess.running = true
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-timers", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = TimersModel.parseStatus(text)
        if (parsed) root.status = parsed
      }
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
      root.refresh()
    }
  }

  Timer {
    interval: root.status.stopwatch.running ? 50 : 500
    running: root.active && root.ticking
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }

  Timer {
    interval: 2000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
