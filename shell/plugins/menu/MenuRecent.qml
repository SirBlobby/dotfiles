import QtQuick
import Quickshell
import Quickshell.Io
import "MenuLayout.js" as MenuLayout

Item {
  id: root
  visible: false

  property var ids: []

  function remember(id) {
    if (!id) return
    root.ids = MenuLayout.rememberRecent(root.ids, id)
    recentFile.setText(JSON.stringify(root.ids) + "\n")
  }

  function applyFile(text) {
    try {
      var parsed = JSON.parse(String(text || "[]"))
      root.ids = Array.isArray(parsed) ? parsed.map(String) : []
    } catch (error) {
      root.ids = []
    }
  }

  FileView {
    id: recentFile
    path: Quickshell.env("HOME") + "/.local/state/blob/settings/menu-recent.json"
    printErrors: false
    onLoaded: root.applyFile(text())
    onLoadFailed: root.applyFile("")
  }
}
