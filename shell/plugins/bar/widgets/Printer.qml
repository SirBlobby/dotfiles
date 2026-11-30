import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "blob.printer-status"

  property bool present: false
  property int jobs: 0
  property bool scanning: false

  readonly property bool busy: jobs > 0 || scanning

  function refresh() {
    if (!summaryProcess.running) summaryProcess.running = true
  }

  visible: present
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: summaryProcess
    command: ["blob-printer", "summary"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var summary = JSON.parse(String(text || "{}"))
          root.present = summary.present === true
          root.jobs = summary.jobs || 0
          root.scanning = summary.scanning === true
        } catch (error) {
          root.present = false
        }
      }
    }
  }

  Timer {
    interval: root.busy ? 3000 : 15000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    active: root.busy
    tooltipText: root.scanning
      ? "Scanning"
      : (root.jobs > 0 ? root.jobs + (root.jobs === 1 ? " job printing" : " jobs printing") : "Printer")
    onPressed: function(mouseButton) {
      root.bar.run(mouseButton === Qt.RightButton
        ? "blob-shell shell toggle blob.printer '{\"tab\":\"scan\"}'"
        : "blob-shell shell toggle blob.printer")
      root.refresh()
    }
  }
}
