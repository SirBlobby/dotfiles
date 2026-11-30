import QtQuick
import Quickshell.Io

Item {
  id: root
  visible: false

  property bool active: false
  property var status: ({
    model: "XPPen Star G640", name: "", connected: false, tabletWidth: 152.4, tabletHeight: 101.6,
    area: { x: 0, y: 0, width: 152.4, height: 101.6 }, rotation: "0", relative: false,
    mapping: { mode: "all" }, monitors: [], screenRatio: 1.7778
  })
  property bool loaded: false
  property string actionMessage: ""
  property var pending: null

  function refresh() {
    if (!statusProcess.running && !actionProcess.running) statusProcess.running = true
  }

  function run(commandArguments) {
    root.actionMessage = ""
    if (actionProcess.running) {
      root.pending = commandArguments
      return
    }
    actionProcess.command = commandArguments
    actionProcess.running = true
  }

  function tablet(commandArguments) {
    run(["blob-tablet"].concat(commandArguments))
  }

  function setArea(x, y, width, height) {
    root.status = Object.assign({}, root.status, { area: { x: x, y: y, width: width, height: height } })
    tablet(["area", x.toFixed(1), y.toFixed(1), width.toFixed(1), height.toFixed(1)])
  }

  function setMapping(mode) {
    root.status = Object.assign({}, root.status, { mapping: Object.assign({}, root.status.mapping, { mode: mode }) })
    run(["blob-toggle-tablet", "set", mode])
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-tablet", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          if (!actionProcess.running) root.status = JSON.parse(String(text || "{}"))
        } catch (error) {
        }
        root.loaded = true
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
      if (root.pending) {
        var next = root.pending
        root.pending = null
        actionProcess.command = next
        actionProcess.running = true
        return
      }
      root.refresh()
    }
  }

  Timer {
    interval: 3000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
