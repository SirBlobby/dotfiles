import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "../world-clock" as WorldClock
import "../world-clock/Model.js" as ClockModel

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null

  readonly property string pluginId: (manifest && manifest.id) || "blob.world-weather"
  readonly property color foreground: Colors.popups.text
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: Style.font.family
  readonly property int columns: store.cityViews.length > 4 ? 3 : 2
  readonly property real cardWidth: (grid.width - grid.spacing * (columns - 1)) / columns
  readonly property string summaryText: {
    var parts = [store.cities.length + (store.cities.length === 1 ? " city" : " cities")]
    if (store.fetchedAt > 0) parts.push("Updated " + Qt.formatTime(new Date(store.fetchedAt), store.use24Hour ? "HH:mm" : "h:mm AP"))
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
    root.opened = true
    store.refresh(false)
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  function openWorldClock() {
    dismiss()
    if (root.shell && typeof root.shell.summon === "function") root.shell.summon("blob.world-clock", "")
  }

  WeatherStore {
    id: store
    legacySettings: ClockModel.legacyEntry(root.shell ? root.shell.shellConfig : null)
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-world-weather"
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
            if (text === "r" || text === "R") store.refresh(true)
            else if (text === "t" || text === "T") store.clock.toggle24Hour()
            else if (text === "c" || text === "C") root.openWorldClock()
          }
          onAltKeyPressed: function(key) { if (key === Qt.Key_T) store.clock.toggleTemperatureUnit() }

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
                    text: "󰖙  Weather"
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.display
                    font.bold: true
                  }

                  Text {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.summaryText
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

              Text {
                visible: store.cityViews.length === 0
                text: "No cities yet. Add places in the clock (c) and their weather shows up here."
                color: root.dimmed
                font.family: root.fontFamily
                font.pixelSize: Style.font.body
                font.italic: true
              }

              Grid {
                id: grid
                width: parent.width
                columns: root.columns
                spacing: Style.space(12)

                Repeater {
                  model: store.cityViews

                  CityWeatherCard {
                    required property var modelData

                    width: root.cardWidth
                    city: modelData
                    forecast: store.forecastFor(modelData.id)
                    useFahrenheit: store.useFahrenheit
                    use24Hour: store.use24Hour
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
                  { key: "Alt+T", action: "°F/°C" },
                  { key: "t", action: "12/24 hours" },
                  { key: "r", action: "refresh" },
                  { key: "c", action: "clock" },
                  { key: "Esc", action: "close" }
                ]
              }
            }
          }
        }
      }
    }
  }
}
