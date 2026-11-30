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

  readonly property string pluginId: (manifest && manifest.id) || "blob.hotspot"

  function focusedScreen() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  }

  function open(payloadJson) {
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

  HotspotStore {
    id: store
    active: root.opened
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-hotspot"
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

            HotspotContent {
              id: content
              width: parent.width
              store: store
              onCloseRequested: root.dismiss()
              onQrRequested: function(iface, ssid) {
                root.dismiss()
                if (root.shell && typeof root.shell.summon === "function") root.shell.summon("blob.wifiqr", JSON.stringify({ iface: iface, ssid: ssid }))
              }
            }
          }
        }
      }
    }
  }
}
