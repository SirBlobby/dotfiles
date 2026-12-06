import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root

  readonly property string home: Quickshell.env("HOME")
  readonly property string brandingPath: home + "/.config/blob/branding/screensaver.txt"

  property string brandingText: ""

  FileView {
    path: root.brandingPath
    watchChanges: true
    printErrors: false
    onLoaded: root.brandingText = text()
    onLoadFailed: root.brandingText = ""
    onFileChanged: reload()
  }
}
