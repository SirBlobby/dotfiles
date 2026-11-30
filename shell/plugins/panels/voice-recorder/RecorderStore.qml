import QtQuick
import Quickshell.Io
import "RecorderModel.js" as RecorderModel

Item {
  id: root
  visible: false

  property bool active: false
  property var status: RecorderModel.emptyStatus()
  property double nowMs: Date.now()

  readonly property real shownSeconds: status.recording
    ? (nowMs - status.startedAt) / 1000
    : (status.latest ? status.latest.seconds : 0)

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function send(commandArguments) {
    if (actionProcess.running) return
    actionProcess.command = ["blob-voice-recorder"].concat(commandArguments)
    actionProcess.running = true
  }

  function toggleRecording() {
    send([root.status.recording ? "stop" : "start"])
  }

  function togglePlayback(which, file) {
    var playingThis = root.status.playing === which && (!file || root.status.playingFile === file)
    send(playingThis ? ["stop-playback"] : (file ? ["play", which, file] : ["play", which]))
  }

  onActiveChanged: if (active) refresh()

  Process {
    id: statusProcess
    command: ["blob-voice-recorder", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.status = RecorderModel.parseStatus(text)
    }
  }

  Process {
    id: actionProcess
    onExited: root.refresh()
  }

  Timer {
    interval: 250
    running: root.active && root.status.recording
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
