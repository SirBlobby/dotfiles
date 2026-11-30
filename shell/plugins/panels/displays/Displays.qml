import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "WallpaperModel.js" as WallpaperModel

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null
  property string selectedName: ""
  property string query: ""

  readonly property string pluginId: (manifest && manifest.id) || "blob.displays"
  readonly property bool globalMode: selectedName === ""
  readonly property string ownPath: globalMode ? "" : String(store.assignments[selectedName] || "")
  readonly property string activePath: globalMode ? store.globalPath : (ownPath || store.globalPath)
  readonly property var shownWallpapers: WallpaperModel.filtered(store.wallpapers, query)

  function focusedScreen() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  }

  function open(payloadJson) {
    root.targetScreen = focusedScreen()
    root.query = ""
    searchField.text = ""
    grid.cursorIndex = -1
    root.opened = true
    store.refresh()
    Qt.callLater(function() {
      keyCatcher.forceActiveFocus()
      grid.showActive()
    })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  function choose(path) {
    store.apply(root.selectedName, path)
  }

  function chooseRandom() {
    var pool = root.shownWallpapers.filter(function(path) { return path !== root.activePath })
    if (pool.length > 0) root.choose(pool[Math.floor(Math.random() * pool.length)])
  }

  function statusText() {
    if (root.globalMode) return "Every screen without its own wallpaper  ·  " + (WallpaperModel.displayName(store.globalPath) || "none set")
    if (root.ownPath) return root.selectedName + " has its own wallpaper  ·  " + WallpaperModel.displayName(root.ownPath)
    return root.selectedName + " follows All screens. Pick one to give it its own"
  }

  WallpaperStore {
    id: store
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    Card {
      id: card
      anchors.centerIn: parent
      width: Math.min(Style.space(960), window.width - Style.space(60))
      padding: Style.space(22)
      fillColor: Util.alpha(Colors.background, Style.panelFillAlpha)
      borderColor: Colors.popups.border

      MouseArea {
        width: card.width - card.padding * 2
        height: layout.implicitHeight
        onClicked: function(mouse) { mouse.accepted = true }

        PanelKeyCatcher {
          id: keyCatcher
          anchors.fill: parent
          blocked: searchField.activeFocus
          onCloseRequested: root.dismiss()
          onMoveRequested: function(dx, dy) { grid.moveCursor(dx, dy) }
          onActivateRequested: grid.activateCursor()
          onTabRequested: function(direction) {
            var names = [""].concat(store.outputs)
            var index = (names.indexOf(root.selectedName) + direction + names.length) % names.length
            root.selectedName = names[index]
          }
          onTextKey: function(text) {
            if (text === "r") { root.chooseRandom(); return }
            if (text === "/") { searchField.forceActiveFocus(); return }
          }

          Column {
            id: layout
            width: parent.width
            spacing: Style.space(14)

            Item {
              width: parent.width
              height: Math.max(titleColumn.implicitHeight, searchField.implicitHeight)

              Column {
                id: titleColumn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(2)

                Text {
                  textFormat: Text.PlainText
                  text: "Wallpapers"
                  color: Colors.foreground
                  font.family: Style.font.family
                  font.pixelSize: Style.font.title
                  font.bold: true
                }

                Text {
                  textFormat: Text.PlainText
                  text: (root.query ? root.shownWallpapers.length + " of " : "") + store.wallpapers.length + " IMAGES"
                  color: Qt.darker(Colors.foreground, 1.5)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                  font.bold: true
                  font.letterSpacing: 1.2
                }
              }

              TextField {
                id: searchField
                anchors.right: shuffleButton.left
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(Style.space(280), parent.width * 0.4)
                placeholderText: "Search   ( / )"
                font.pixelSize: Style.font.bodySmall
                onTextChanged: {
                  root.query = text
                  grid.cursorIndex = -1
                }
                Keys.onPressed: function(event) {
                  if (event.key === Qt.Key_Escape) {
                    if (text !== "") text = ""
                    else keyCatcher.forceActiveFocus()
                    event.accepted = true
                  } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    keyCatcher.forceActiveFocus()
                    grid.moveCursor(0, 0)
                    event.accepted = true
                  }
                }
              }

              CardIconButton {
                id: shuffleButton
                anchors.right: closeButton.left
                anchors.rightMargin: Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
                icon: ""
                onActivated: root.chooseRandom()
              }

              CardIconButton {
                id: closeButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: ""
                onActivated: root.dismiss()
              }
            }

            Item {
              width: parent.width
              height: monitorPicker.height

              MonitorPicker {
                id: monitorPicker
                anchors.left: parent.left
                outputs: store.outputs
                selectedName: root.selectedName
                globalPath: store.globalPath
                assignments: store.assignments
                onPicked: function(name) { root.selectedName = name }
              }

              Column {
                anchors.left: monitorPicker.right
                anchors.leftMargin: Style.space(16)
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(8)

                Text {
                  width: parent.width
                  wrapMode: Text.WordWrap
                  textFormat: Text.PlainText
                  text: root.statusText()
                  color: Qt.darker(Colors.foreground, 1.2)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Button {
                  visible: root.ownPath !== ""
                  iconText: ""
                  text: "Follow All screens"
                  fontSize: Style.font.caption
                  bordered: true
                  onClicked: store.clear(root.selectedName)
                }
              }
            }

            PanelSeparator {
              width: parent.width
            }

            WallpaperGrid {
              id: grid
              width: parent.width
              height: Math.min(Style.space(470), window.height - Style.space(360))
              wallpapers: root.shownWallpapers
              activePath: root.activePath
              onChosen: function(path) { root.choose(path) }
              onHovered: function(index) { cursorIndex = index }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              textFormat: Text.PlainText
              text: "Arrows move   ·   Enter applies   ·   Tab switches screen   ·   R random   ·   / search   ·   Esc closes"
              color: Qt.darker(Colors.foreground, 1.7)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
            }
          }
        }
      }
    }
  }
}
