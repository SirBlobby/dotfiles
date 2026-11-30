import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui
import "../../panels/timers/TimersModel.js" as TimersModel

BarWidget {
  id: root
  moduleName: "blob.timer-countdown"

  property var status: TimersModel.emptyStatus()
  property double nowMs: Date.now()

  readonly property var runningTimers: status.timers
    .filter(function(timer) { return timer.state === "running" })
    .sort(function(first, second) { return first.endsAt - second.endsAt })
  readonly property bool ringing: status.ringing !== null && status.ringing !== undefined
  readonly property string label: {
    if (ringing) return "󱎫  " + status.ringing.title
    if (runningTimers.length > 0) return "󱎫 " + TimersModel.clock(Math.ceil(TimersModel.timerSeconds(runningTimers[0], nowMs)))
    if (status.stopwatch.running) return "\uf2f2 " + TimersModel.clock(TimersModel.stopwatchElapsed(status.stopwatch, nowMs) / 1000)
    return ""
  }

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  visible: label !== ""
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: statusProcess
    command: ["blob-timers", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = TimersModel.parseStatus(text)
        if (parsed) root.status = parsed
      }
    }
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Timer {
    interval: 1000
    running: root.visible
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.label
    fontSize: Style.font.caption
    horizontalMargin: 6
    tooltipText: root.ringing ? "Click to open, then Stop" : (root.runningTimers.length > 1 ? root.runningTimers.length + " timers running" : "Alarms and timers")
    onPressed: function() { root.bar.run("blob-shell shell toggle blob.timers") }
  }
}
