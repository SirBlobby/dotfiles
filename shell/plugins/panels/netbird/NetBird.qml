import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "NetBirdModel.js" as NetBirdModel

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null
  property double nowMs: Date.now()
  property bool onlineOnly: false

  readonly property string pluginId: (manifest && manifest.id) || "blob.netbird"
  readonly property color foreground: Colors.popups.text
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: Style.font.family
  readonly property var shownPeers: onlineOnly ? netbirdStore.peers.filter(function(peer) { return peer.online }) : netbirdStore.peers
  readonly property color stateColor: netbirdStore.connected ? Colors.accent : (netbirdStore.needsLogin || netbirdStore.daemonStatus === "DaemonDown" ? Colors.urgent : dimmed)
  readonly property string primaryActionText: {
    if (!netbirdStore.installed) return ""
    if (netbirdStore.needsLogin) return "Sign in"
    if (netbirdStore.connected || netbirdStore.daemonStatus === "Connecting") return "Disconnect"
    return "Connect"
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
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  function primaryAction() {
    if (netbirdStore.busy || !netbirdStore.installed) return
    if (netbirdStore.needsLogin) netbirdStore.signIn()
    else if (netbirdStore.connected || netbirdStore.daemonStatus === "Connecting") netbirdStore.disconnect()
    else netbirdStore.connect()
  }

  NetBirdStore {
    id: netbirdStore
    active: root.opened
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
    WlrLayershell.namespace: "blob-netbird"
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
      width: Math.min(Style.space(860), window.width - Style.space(40))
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
          onActivateRequested: root.primaryAction()
          onTextKey: function(text) {
            if (text === "r" || text === "R") netbirdStore.refresh()
            else if (text === "c" || text === "C") root.primaryAction()
            else if (text === "o" || text === "O") root.onlineOnly = !root.onlineOnly
            else if (text === "p" || text === "P") deviceDetails.profiles.startAdding()
            else if (text >= "1" && text <= "9") {
              var profile = netbirdStore.profiles[Number(text) - 1]
              if (profile) netbirdStore.selectProfile(profile.name)
            }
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
                height: Math.max(titleColumn.implicitHeight, actionRow.implicitHeight)

                Column {
                  id: titleColumn
                  anchors.left: parent.left
                  anchors.right: actionRow.left
                  anchors.rightMargin: Style.space(16)
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(4)

                  Text {
                    textFormat: Text.PlainText
                    text: "󰢭  NetBird"
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.display
                    font.bold: true
                  }

                  Row {
                    spacing: Style.space(8)

                    Rectangle {
                      anchors.verticalCenter: parent.verticalCenter
                      width: Style.space(8)
                      height: width
                      radius: width / 2
                      color: root.stateColor
                    }

                    Text {
                      textFormat: Text.PlainText
                      text: !netbirdStore.loaded ? "Checking…"
                        : (!netbirdStore.installed ? "Not installed"
                          : NetBirdModel.stateLabel(netbirdStore.daemonStatus)
                            + (netbirdStore.connected ? "   ·   " + netbirdStore.onlinePeers + " of " + netbirdStore.peers.length + " peers online" : ""))
                      color: root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.bodySmall
                    }
                  }
                }

                Row {
                  id: actionRow
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(10)

                  Button {
                    visible: root.primaryActionText !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: netbirdStore.busy ? "Working…" : root.primaryActionText
                    bordered: true
                    active: !netbirdStore.connected
                    enabled: !netbirdStore.busy
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    onClicked: root.primaryAction()
                  }

                  Text {
                    anchors.verticalCenter: parent.verticalCenter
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
              }

              Text {
                visible: text !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: !netbirdStore.installed ? "Install netbird-bin to use NetBird."
                  : (netbirdStore.daemonStatus === "DaemonDown" ? "The NetBird service is not running. Start it with: sudo systemctl start netbird@main"
                    : (netbirdStore.needsLogin ? "Your login has expired. Sign in opens a terminal and your browser to log in again."
                      : (netbirdStore.actionMessage !== "" ? netbirdStore.actionMessage : netbirdStore.managementError)))
                color: Colors.urgent
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }

              Row {
                id: body
                width: parent.width
                spacing: Style.space(32)

                DeviceDetails {
                  id: deviceDetails
                  onProfileEditingFinished: keyCatcher.forceActiveFocus()
                  width: (body.width - body.spacing) * 0.42
                  store: netbirdStore
                  foreground: root.foreground
                  fontFamily: root.fontFamily
                }

                Column {
                  width: body.width - (body.width - body.spacing) * 0.42 - body.spacing
                  spacing: Style.space(8)

                  Item {
                    width: parent.width
                    height: Math.max(peersHeader.implicitHeight, filterButton.implicitHeight)

                    PanelSectionHeader {
                      id: peersHeader
                      anchors.left: parent.left
                      anchors.verticalCenter: parent.verticalCenter
                      text: "PEERS  " + root.shownPeers.length
                      foreground: root.foreground
                      fontFamily: root.fontFamily
                    }

                    Button {
                      id: filterButton
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      text: root.onlineOnly ? "Online only" : "All peers"
                      fontSize: Style.font.caption
                      bordered: true
                      active: root.onlineOnly
                      foreground: root.foreground
                      fontFamily: root.fontFamily
                      onClicked: root.onlineOnly = !root.onlineOnly
                    }
                  }

                  Text {
                    visible: root.shownPeers.length === 0
                    textFormat: Text.PlainText
                    text: netbirdStore.connected ? "No peers to show" : "Connect to see your peers"
                    color: root.dimmed
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    font.italic: true
                  }

                  ListView {
                    width: parent.width
                    height: Math.min(contentHeight, Style.space(420))
                    clip: true
                    spacing: Style.space(6)
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.shownPeers

                    delegate: PeerRow {
                      required property var modelData
                      width: ListView.view.width
                      peer: modelData
                      nowMs: root.nowMs
                      foreground: root.foreground
                      fontFamily: root.fontFamily
                      onCopyRequested: function(text) { netbirdStore.copy(text) }
                    }
                  }
                }
              }

              PanelSeparator {
                foreground: root.foreground
              }

              Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: "c  connect / disconnect      1-9  switch profile      p  add profile      o  online only      r  refresh      click a peer  copy its IP      Esc  close"
                color: root.dimmed
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
        }
      }
    }
  }
}
