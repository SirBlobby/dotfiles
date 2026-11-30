import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "blob.screen-share"

  property var sharingApps: []
  property string castingTo: ""
  property bool streaming: false

  readonly property bool sharing: sharingApps.length > 0 || castingTo !== "" || streaming
  readonly property string tooltip: {
    var parts = []
    if (sharingApps.length > 0) parts.push("Sharing your screen with " + sharingApps.join(", "))
    if (castingTo !== "") parts.push("Casting to " + castingTo)
    if (streaming) parts.push("Streaming with Sunshine")
    return parts.join("\n")
  }

  function refresh() {
    if (!summaryProcess.running) summaryProcess.running = true
  }

  visible: sharing
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: summaryProcess
    command: ["blob-cast", "summary"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var summary = JSON.parse(String(text || "{}"))
          root.sharingApps = summary.shares || []
          root.castingTo = summary.casting || ""
          root.streaming = summary.streaming === true
        } catch (error) {
          root.sharingApps = []
        }
      }
    }
  }

  Timer {
    interval: 4000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰄘"
    active: true
    tooltipText: root.tooltip
    onPressed: function(mouseButton) { root.bar.run("blob-shell shell toggle blob.cast") }
  }
}
