import QtQuick
import Quickshell.Io
import "RazerModel.js" as RazerModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: RazerModel.emptyStatus()
  property bool loaded: false
  property bool busy: false
  property string actionMessage: ""
  property var pending: []

  function refresh() {
    if (!statusProcess.running && !actionProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    root.actionMessage = ""
    if (actionProcess.running) {
      root.pending = [commandArguments]
      return
    }
    root.busy = true
    actionProcess.command = ["blob-razer"].concat(commandArguments)
    actionProcess.running = true
  }

  function preview(changes) {
    root.status = Object.assign({}, root.status, changes)
  }

  function setEffect(effect) {
    preview({ effect: effect, lightsOn: effect !== "none" })
    send(["effect", effect])
  }

  function setColour(colour) {
    var effect = RazerModel.COLOUR_EFFECTS.indexOf(root.status.effect) !== -1 ? root.status.effect : "static"
    preview({ colour: colour, random: false, effect: effect })
    send(["colour", colour])
  }

  function setBrightness(value) {
    preview({ brightness: Math.round(value) })
    send(["brightness", String(Math.round(value))])
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-razer", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = RazerModel.parseStatus(text)
        if (parsed && !actionProcess.running) root.status = parsed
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
      if (root.pending.length > 0) {
        var next = root.pending[0]
        root.pending = []
        actionProcess.command = ["blob-razer"].concat(next)
        actionProcess.running = true
        return
      }
      root.busy = false
      root.refresh()
    }
  }

  Timer {
    interval: 5000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
