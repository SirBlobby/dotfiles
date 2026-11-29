import QtQuick
import Quickshell.Io
import "MenuLayout.js" as MenuLayout

Item {
  id: root
  visible: false

  property string blobPath: ""
  property var bindings: []

  function reload() {
    if (!root.blobPath || bindingsProcess.running) return
    bindingsProcess.running = true
  }

  Component.onCompleted: reload()

  Process {
    id: bindingsProcess
    command: ["bash", "-c", "cat \"$1\"/default/hypr/bindings/*.lua \"$HOME\"/.config/hypr/bindings.lua 2>/dev/null", "bash", root.blobPath]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.bindings = MenuLayout.parseBindings(text)
    }
  }
}
