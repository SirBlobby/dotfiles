import QtQuick
import Quickshell
import Quickshell.Io
import "PrinterModel.js" as PrinterModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: PrinterModel.emptyStatus()
  property bool loaded: false
  property bool busy: false
  property bool searchingScanner: false
  property string actionMessage: ""

  readonly property var scan: status.scan

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = ["blob-printer"].concat(commandArguments)
    actionProcess.running = true
  }

  function setScanOption(key, value) {
    var settings = Object.assign({}, root.status.scan.settings)
    settings[key] = value
    var scanState = Object.assign({}, root.status.scan, { settings: settings })
    root.status = Object.assign({}, root.status, { scan: scanState })
    Quickshell.execDetached(["blob-printer", "set", key, value])
  }

  function findScanner() {
    if (scannerProcess.running || !root.status.scan.available) return
    root.searchingScanner = true
    scannerProcess.running = true
  }

  function startScan() {
    if (root.status.scan.scanning) return
    Quickshell.execDetached(["blob-printer", "scan"])
    var scanState = Object.assign({}, root.status.scan, { scanning: true, error: "" })
    root.status = Object.assign({}, root.status, { scan: scanState })
    refreshSoon.restart()
  }

  function open(action) {
    Quickshell.execDetached(["blob-printer", action])
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-printer", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = PrinterModel.parseStatus(text)
        if (parsed) root.status = parsed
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
      root.refresh()
    }
  }

  Process {
    id: scannerProcess
    command: ["blob-printer", "scanners"]
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: {
      root.searchingScanner = false
      root.refresh()
    }
  }

  Timer {
    id: refreshSoon
    interval: 1000
    onTriggered: root.refresh()
  }

  Timer {
    interval: root.status.scan.scanning ? 1500 : 4000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
