import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null
  property bool showingSettings: false

  readonly property string pluginId: (manifest && manifest.id) || "blob.energy"

  function focusedScreen() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  }

  function open(payloadJson) {
    root.showingSettings = false
    root.targetScreen = focusedScreen()
    root.opened = true
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  EnergyStore {
    id: store
    active: root.opened
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-energy"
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
      width: Math.min(Style.space(540), window.width - Style.space(40))
      padding: Style.space(24)
      fillColor: Util.alpha(Colors.background, Style.panelFillAlpha)
      borderColor: Colors.popups.border

      MouseArea {
        width: card.width - card.padding * 2
        height: keyCatcher.height
        onClicked: function(mouse) { mouse.accepted = true }

        PanelKeyCatcher {
          id: keyCatcher
          width: parent.width
          height: Math.min(content.implicitHeight, window.height - Style.space(100))
          blocked: content.editing
          onCloseRequested: root.dismiss()

          Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Item {
              id: content
              width: parent.width
              implicitHeight: settingsPage.visible ? settingsPage.implicitHeight : mainPage.implicitHeight

              readonly property bool editing: mainPage.editing || settingsPage.editing

              EnergyContent {
                id: mainPage
                visible: !root.showingSettings
                width: parent.width
                store: store
                onCloseRequested: root.dismiss()
                onSettingsRequested: root.showingSettings = true
              }

              EnergySettings {
                id: settingsPage
                visible: root.showingSettings
                width: parent.width
                store: store
                onBackRequested: root.showingSettings = false
              }
            }
          }
        }
      }
    }
  }
}
