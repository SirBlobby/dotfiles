import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "../world-clock" as WorldClock
import "TrafficModel.js" as TrafficModel

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null
  property double nowMs: Date.now()

  readonly property string pluginId: (manifest && manifest.id) || "blob.traffic"
  readonly property color foreground: Colors.popups.text
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: Style.font.family
  readonly property var markers: TrafficModel.mapMarkers(trafficStore.connections)
  readonly property string subtitle: {
    var parts = [trafficStore.connections.length + (trafficStore.connections.length === 1 ? " connection" : " connections")]
    parts.push(trafficStore.apps.length + (trafficStore.apps.length === 1 ? " app" : " apps"))
    if (trafficStore.firewall.installed) parts.push(trafficStore.firewall.enabled ? "Firewall on" : "Firewall off")
    return parts.join("   ·   ")
  }

  function focusedScreen() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  }

  function open(payloadJson) {
    root.targetScreen = focusedScreen()
    root.nowMs = Date.now()
    root.opened = true
    clockStore.refresh()
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  TrafficStore {
    id: trafficStore
    active: root.opened
  }

  WorldClock.WorldClockStore {
    id: clockStore
  }

  Timer {
    interval: 30000
    running: root.opened
    repeat: true
    onTriggered: root.nowMs = Date.now()
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-traffic"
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
      width: Math.min(Style.space(1180), window.width - Style.space(40))
      padding: Style.space(28)
      fillColor: Util.alpha(Colors.background, Style.panelFillAlpha)
      borderColor: Colors.popups.border

      MouseArea {
        width: card.width - card.padding * 2
        height: keyCatcher.height
        onClicked: function(mouse) { mouse.accepted = true }

        PanelKeyCatcher {
          id: keyCatcher
          width: parent.width
          height: Math.min(layout.implicitHeight, window.height - Style.space(120))
          onCloseRequested: root.dismiss()
          onTextKey: function(text) {
            if (text === "r" || text === "R") trafficStore.refresh()
            else if ((text === "f" || text === "F") && trafficStore.firewall.installed) trafficStore.setFirewall(!trafficStore.firewall.enabled)
          }

          Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: layout.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
              id: layout
              width: parent.width
              spacing: Style.space(20)

              Item {
                width: parent.width
                height: Math.max(titleColumn.implicitHeight, closeButton.implicitHeight)

                Column {
                  id: titleColumn
                  anchors.left: parent.left
                  anchors.right: closeButton.left
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(4)

                  Text {
                    textFormat: Text.PlainText
                    text: "󰌘  Traffic"
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.display
                    font.bold: true
                  }

                  Text {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.subtitle
                    color: root.dimmed
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                  }
                }

                Text {
                  id: closeButton
                  anchors.right: parent.right
                  anchors.top: parent.top
                  text: "✕"
                  color: closeMouse.containsMouse ? Colors.urgent : root.dimmed
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.title

                  MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    anchors.margins: -Style.space(6)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.dismiss()
                  }
                }
              }

              TrafficMapSection {
                width: parent.width
                store: trafficStore
                markers: root.markers
                home: clockStore.homeCity
                foreground: root.foreground
                fontFamily: root.fontFamily
              }

              Row {
                id: body
                width: parent.width
                spacing: Style.space(32)

                Column {
                  id: leftColumn
                  width: (body.width - body.spacing) * 0.46
                  spacing: Style.space(18)

                  FirewallControls {
                    width: parent.width
                    store: trafficStore
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                  }

                  PanelSeparator {
                    foreground: root.foreground
                  }

                  AppTrafficList {
                    width: parent.width
                    apps: trafficStore.apps
                    totals: trafficStore.totals
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                  }
                }

                Column {
                  width: body.width - leftColumn.width - body.spacing
                  spacing: Style.space(18)

                  ConnectionList {
                    width: parent.width
                    store: trafficStore
                    connections: trafficStore.connections
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    listHeight: Style.space(420)
                  }

                  PanelSeparator {
                    foreground: root.foreground
                  }

                  BlockedList {
                    width: parent.width
                    store: trafficStore
                    blocked: trafficStore.blocked
                    firewallEnabled: trafficStore.firewall.enabled
                    nowMs: root.nowMs
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                  }
                }
              }

              PanelSeparator {
                foreground: root.foreground
              }

              WorldClock.KeyHints {
                width: parent.width
                foreground: root.foreground
                fontFamily: root.fontFamily
                hints: [
                  { key: "f", action: "firewall on/off" },
                  { key: "r", action: "refresh" },
                  { key: "Esc", action: "close" },
                  { key: "hover", action: "block a connection" }
                ]
              }
            }
          }
        }
      }
    }
  }
}
