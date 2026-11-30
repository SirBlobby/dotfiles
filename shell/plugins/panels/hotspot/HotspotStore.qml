import QtQuick
import Quickshell.Io

Item {
  id: root
  visible: false

  property bool active: false
  property var status: ({ available: true, interface: "", configured: false, ssid: "", band: "auto", state: "off", upstream: "", wifiIsUpstream: false, clients: [] })
  property bool loaded: false
  property bool busy: false
  property string actionMessage: ""
  property string revealedPassword: ""

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function run(commandArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = ["blob-hotspot"].concat(commandArguments)
    actionProcess.running = true
  }

  function save(ssid, band, password) {
    if (saveProcess.running) return
    root.busy = true
    root.actionMessage = ""
    saveProcess.secret = password
    saveProcess.command = ["blob-hotspot", "save", ssid, band]
    saveProcess.running = true
  }

  function revealPassword() {
    if (!passwordProcess.running) passwordProcess.running = true
  }

  onActiveChanged: {
    if (active) refresh()
    else revealedPassword = ""
  }

  Process {
    id: statusProcess
    command: ["blob-hotspot", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.status = JSON.parse(String(text || "{}"))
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
      root.busy = false
      if (exitCode === 0) root.actionMessage = ""
      settle.restart()
    }
  }

  Process {
    id: saveProcess
    property string secret: ""
    stdinEnabled: true
    onStarted: {
      write(secret + "\n")
      secret = ""
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: function(exitCode) {
      root.busy = false
      if (exitCode === 0) root.actionMessage = ""
      root.revealedPassword = ""
      settle.restart()
    }
  }

  Process {
    id: passwordProcess
    command: ["blob-hotspot", "password"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.revealedPassword = String(text || "").trim()
    }
  }

  Timer {
    id: settle
    interval: 1500
    onTriggered: root.refresh()
  }

  Timer {
    interval: 3000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
