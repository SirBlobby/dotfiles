import QtQuick
import Quickshell.Io
import "TrafficModel.js" as TrafficModel

Item {
  id: root
  visible: false

  property bool active: false
  property var firewall: ({ installed: false, enabled: false, incoming: "deny", outgoing: "allow", ruleCount: 0, blockedAddresses: [] })
  property bool geoAvailable: false
  property var connections: []
  property var blocked: []
  property var counters: ({})
  property real sampledAt: 0
  property bool busy: false
  property string actionError: ""
  property bool geoDownloading: false
  property bool geoDownloadFailed: false
  property bool geoDownloadAttempted: false

  readonly property var apps: TrafficModel.appTotals(connections)
  readonly property var totals: TrafficModel.totals(apps)
  readonly property var placeSummary: TrafficModel.placeCount(connections)

  function refresh() {
    if (!snapshotProcess.running) snapshotProcess.running = true
  }

  function applySnapshot(text) {
    var parsed = null
    try {
      parsed = JSON.parse(String(text || ""))
    } catch (error) {
      return
    }
    if (!parsed) return
    var now = Date.now()
    var seconds = root.sampledAt > 0 ? (now - root.sampledAt) / 1000 : 0
    var rated = TrafficModel.withRates(parsed.connections || [], root.counters, seconds)
    root.connections = rated.connections
    root.counters = rated.counters
    root.sampledAt = now
    root.firewall = parsed.firewall || root.firewall
    root.geoAvailable = parsed.geoAvailable === true
    root.blocked = parsed.blocked || []
    if (!root.geoDownloadAttempted) downloadGeoData()
  }

  function downloadGeoData() {
    if (geoProcess.running) return
    root.geoDownloadAttempted = true
    root.geoDownloadFailed = false
    root.geoDownloading = true
    geoProcess.running = true
  }

  function runAction(actionArguments) {
    if (actionProcess.running) return
    root.busy = true
    root.actionError = ""
    actionProcess.command = ["blob-traffic"].concat(actionArguments)
    actionProcess.running = true
  }

  function setFirewall(enabled) { runAction(["firewall", enabled ? "on" : "off"]) }
  function setOutgoing(policy) { runAction(["outgoing", policy]) }
  function setIncoming(policy) { runAction(["incoming", policy]) }
  function blockAddress(address) { runAction(["block", address]) }
  function unblockAddress(address) { runAction(["unblock", address]) }

  function isBlocked(address) {
    var list = root.firewall.blockedAddresses || []
    return list.indexOf(address) !== -1
  }

  onActiveChanged: {
    if (!active) return
    root.counters = {}
    root.sampledAt = 0
    refresh()
  }

  Process {
    id: snapshotProcess
    command: ["blob-traffic", "snapshot"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySnapshot(text)
    }
  }

  Process {
    id: actionProcess
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: if (String(text || "").trim() !== "") root.actionError = String(text).trim()
    }
    onExited: function(exitCode) {
      root.busy = false
      if (exitCode === 126 || exitCode === 127) root.actionError = "Authentication was cancelled"
      else if (exitCode !== 0 && root.actionError === "") root.actionError = "The firewall change failed"
      root.refresh()
    }
  }

  Process {
    id: geoProcess
    command: ["blob-traffic", "geo-update"]
    onExited: function(exitCode) {
      root.geoDownloading = false
      root.geoDownloadFailed = exitCode !== 0
      root.refresh()
    }
  }

  Timer {
    interval: 2000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
