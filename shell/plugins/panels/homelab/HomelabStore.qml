import QtQuick
import Quickshell.Io

Item {
  id: root
  visible: false

  property bool active: false
  property string service: "plex"
  property var config: ({})
  property var statuses: ({})
  property bool loaded: false
  property bool busy: false
  property string actionMessage: ""

  readonly property var current: statuses[service] || ({ ok: false, error: "", configured: false })

  function refresh() {
    if (!statusProcess.running) {
      statusProcess.service = root.service
      statusProcess.command = ["blob-homelab", "status", root.service]
      statusProcess.running = true
    }
  }

  function loadConfig() {
    if (!configProcess.running) configProcess.running = true
  }

  function saveSetup(service, url, username, secret) {
    if (setupProcess.running) return
    root.actionMessage = ""
    setupProcess.secret = secret
    setupProcess.command = ["blob-homelab", "setup", service, url, username]
    setupProcess.running = true
  }

  function forget(service) {
    run(["blob-homelab", "forget", service])
  }

  function torrent(action, value) {
    run(["blob-homelab", "qbittorrent", action].concat(value ? [value] : []))
  }

  function run(commandArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = commandArguments
    actionProcess.running = true
  }

  onActiveChanged: if (active) {
    loadConfig()
    refresh()
  }
  onServiceChanged: if (active) refresh()

  Process {
    id: statusProcess
    property string service: ""
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var next = Object.assign({}, root.statuses)
          next[statusProcess.service] = JSON.parse(String(text || "{}"))
          root.statuses = next
        } catch (error) {
        }
        root.loaded = true
      }
    }
  }

  Process {
    id: configProcess
    command: ["blob-homelab", "config"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.config = JSON.parse(String(text || "{}"))
        } catch (error) {
        }
      }
    }
  }

  Process {
    id: setupProcess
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
      if (exitCode === 0) root.actionMessage = ""
      root.loadConfig()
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
      root.loadConfig()
      root.refresh()
    }
  }

  Timer {
    interval: root.service === "qbittorrent" ? 2000 : 5000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
