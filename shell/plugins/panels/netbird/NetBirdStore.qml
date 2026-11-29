import QtQuick
import Quickshell
import Quickshell.Io
import "NetBirdModel.js" as NetBirdModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: ({})
  property bool loaded: false
  property bool busy: false
  property string actionMessage: ""
  property var profiles: []

  readonly property bool installed: status.installed !== false
  readonly property string daemonStatus: String(status.daemonStatus || (loaded ? "DaemonDown" : ""))
  readonly property bool connected: daemonStatus === "Connected"
  readonly property bool needsLogin: NetBirdModel.needsLogin(daemonStatus)
  readonly property var peers: NetBirdModel.peers(status)
  readonly property int onlinePeers: peers.filter(function(peer) { return peer.online }).length
  readonly property string managementHost: NetBirdModel.hostOf(status.management ? status.management.url : "")
  readonly property string managementError: status.management && !status.management.connected ? String(status.management.error || "") : ""
  readonly property var events: NetBirdModel.recentEvents(status, 5)
  readonly property var networks: NetBirdModel.networkList(status)

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function refreshProfiles() {
    if (!profilesProcess.running) profilesProcess.running = true
  }

  function runAction(action, profileName) {
    if (actionProcess.running) return
    root.busy = true
    root.actionMessage = ""
    actionProcess.command = profileName ? ["blob-netbird", action, profileName] : ["blob-netbird", action]
    actionProcess.running = true
  }

  function selectProfile(name) {
    var current = root.profiles.filter(function(profile) { return profile.active })[0]
    if (!current || current.name !== name) runAction("select", name)
  }

  function addProfile(name) { runAction("add", name) }
  function removeProfile(name) { runAction("remove", name) }

  function connect() {
    if (root.needsLogin) signIn()
    else runAction("up")
  }

  function disconnect() { runAction("down") }

  function signIn() {
    Quickshell.execDetached(["blob-netbird", "login"])
    refreshSoon.restart()
  }

  function copy(text) {
    if (text) Quickshell.execDetached(["wl-copy", String(text)])
  }

  onActiveChanged: if (active) {
    refresh()
    refreshProfiles()
  }

  Process {
    id: statusProcess
    command: ["blob-netbird", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.status = JSON.parse(String(text || "{}"))
        } catch (error) {
          root.status = { installed: true, daemonStatus: "DaemonDown" }
        }
        root.loaded = true
      }
    }
  }

  Process {
    id: actionProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.actionMessage = String(text || "").trim()
    }
    onExited: function(exitCode) {
      root.busy = false
      if (exitCode === 0) root.actionMessage = ""
      root.refresh()
      root.refreshProfiles()
    }
  }

  Process {
    id: profilesProcess
    command: ["blob-netbird", "profiles"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.profiles = JSON.parse(String(text || "[]"))
        } catch (error) {
          root.profiles = []
        }
      }
    }
  }

  Timer {
    id: refreshSoon
    interval: 3000
    onTriggered: root.refresh()
  }

  Timer {
    interval: 3000
    running: root.active
    repeat: true
    onTriggered: root.refresh()
  }
}
