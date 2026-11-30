import QtQuick
import Quickshell.Io

Item {
  id: root
  visible: false

  property bool active: false
  property var status: ({ running: false, settings: {}, currencies: [] })
  property var history: ({ title: "", unit: "W", points: [], rows: [] })
  property bool loaded: false
  property string span: "day"
  property string customFrom: ""
  property string customTo: ""
  property string actionMessage: ""

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function loadHistory() {
    if (historyProcess.running) return
    historyProcess.command = root.span === "custom"
      ? ["blob-energy", "history", "custom", root.customFrom, root.customTo]
      : ["blob-energy", "history", root.span]
    historyProcess.running = true
  }

  function setSpan(value) {
    root.span = value
    if (value !== "custom" || (root.customFrom !== "" && root.customTo !== "")) loadHistory()
  }

  function setOption(key, value) {
    if (settingProcess.running) return
    root.actionMessage = ""
    settingProcess.command = ["blob-energy", "set", key, String(value)]
    settingProcess.running = true
  }

  function parse(text, fallback) {
    try {
      return JSON.parse(String(text || ""))
    } catch (error) {
      return fallback
    }
  }

  onActiveChanged: if (active) {
    refresh()
    loadHistory()
  }

  Process {
    id: statusProcess
    command: ["blob-energy", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = root.parse(text, null)
        if (parsed) root.status = parsed
        root.loaded = true
      }
    }
  }

  Process {
    id: historyProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = root.parse(text, null)
        if (parsed) root.history = parsed
      }
    }
  }

  Process {
    id: settingProcess
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: {
      root.refresh()
      root.loadHistory()
    }
  }

  Timer {
    interval: 5000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }

  Timer {
    interval: 60000
    running: root.active
    repeat: true
    onTriggered: root.loadHistory()
  }
}
