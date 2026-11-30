import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "blob.energy-meter"

  property bool running: false
  property real watts: 0
  property bool onBattery: false

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  visible: running
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: statusProcess
    command: ["blob-energy", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var status = JSON.parse(String(text || "{}"))
          root.running = status.running === true
          root.watts = status.watts || 0
          root.onBattery = status.onBattery === true
        } catch (error) {
          root.running = false
        }
      }
    }
  }

  Timer {
    interval: 10000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: " " + Math.round(root.watts) + " W"
    fontSize: Style.font.caption
    horizontalMargin: 6
    tooltipText: root.onBattery ? "Power draw from the battery" : "Estimated power draw"
    onPressed: function() { root.bar.run("blob-shell shell toggle blob.energy") }
  }
}
