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
  property string selectedCityId: ""

  readonly property string pluginId: (manifest && manifest.id) || "blob.world-weather"
  readonly property color foreground: Colors.popups.text
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: Style.font.family
  readonly property int columns: store.cityViews.length > 4 ? 3 : 2
  readonly property real cardWidth: (grid.width - grid.spacing * (columns - 1)) / columns
  readonly property int selectedIndex: {
    for (var i = 0; i < store.cityViews.length; i++)
      if (store.cityViews[i].id === selectedCityId) return i
    return -1
  }
  readonly property var selectedCity: selectedIndex >= 0 ? store.cityViews[selectedIndex] : null
  readonly property bool showingDetail: selectedCity !== null
  readonly property string summaryText: {
    var parts = showingDetail
      ? [selectedCity.region || "", selectedCity.home ? "Home" : ""].filter(function(part) { return part !== "" })
      : [store.cities.length + (store.cities.length === 1 ? " city" : " cities")]
    var updatedAt = showingDetail ? detailStore.fetchedTimes[selectedCity.id] || 0 : store.fetchedAt
    if (updatedAt > 0) parts.push("Updated " + Qt.formatTime(new Date(updatedAt), store.use24Hour ? "HH:mm" : "h:mm AP"))
    return parts.join("   ·   ")
  }

  function focusedScreen() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  }

  function payloadCityId(payloadJson) {
    try {
      var payload = JSON.parse(String(payloadJson || "{}"))
      return payload && payload.cityId ? String(payload.cityId) : ""
    } catch (error) {
      return ""
    }
  }

  function open(payloadJson) {
    root.targetScreen = focusedScreen()
    root.selectedCityId = payloadCityId(payloadJson)
    root.opened = true
    store.refresh(false)
    detailStore.refresh(false)
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  onSelectedCityIdChanged: layoutFlickable.contentY = 0

  function selectCity(cityId) {
    root.selectedCityId = cityId
  }

  function showAllCities() {
    root.selectedCityId = ""
  }

  function stepCity(direction) {
    var count = store.cityViews.length
    if (!root.showingDetail || count === 0) return
    root.selectedCityId = store.cityViews[(root.selectedIndex + direction + count) % count].id
  }

  function selectCityByNumber(text) {
    var number = parseInt(text, 10)
    if (number >= 1 && number <= store.cityViews.length) root.selectCity(store.cityViews[number - 1].id)
  }

  function refreshAll() {
    store.refresh(true)
    if (root.showingDetail) detailStore.refresh(true)
  }

  function handleTextKey(text) {
    if (text === "r" || text === "R") root.refreshAll()
    else if (text === "t" || text === "T") store.clock.toggle24Hour()
    else if (text === "c" || text === "C") root.openWorldClock()
    else if (text === "\b") root.showAllCities()
    else if (/^[1-9]$/.test(text)) root.selectCityByNumber(text)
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

  DetailStore {
    id: detailStore
    city: root.selectedCity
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
          onCloseRequested: root.showingDetail ? root.showAllCities() : root.dismiss()
          onMoveRequested: function(dx, dy) { if (dx !== 0) root.stepCity(dx) }
          onTextKey: function(text) { root.handleTextKey(text) }
          onAltKeyPressed: function(key) { if (key === Qt.Key_T) store.clock.toggleTemperatureUnit() }

          Flickable {
            id: layoutFlickable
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

                  Row {
                    spacing: Style.space(12)

                    Text {
                      visible: root.showingDetail
                      anchors.verticalCenter: parent.verticalCenter
                      textFormat: Text.PlainText
                      text: "󰁍"
                      color: backMouse.containsMouse ? Colors.accent : root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.display

                      MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        anchors.margins: -Style.space(6)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.showAllCities()
                      }
                    }

                    Text {
                      textFormat: Text.PlainText
                      text: root.showingDetail ? root.selectedCity.name : "󰖙  Weather"
                      color: root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.display
                      font.bold: true
                    }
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
                visible: !root.showingDetail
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
                    onSelected: root.selectCity(modelData.id)
                  }
                }
              }

              CityDetail {
                visible: root.showingDetail
                width: parent.width
                detail: detailStore.detail
                forecast: root.selectedCity ? store.forecastFor(root.selectedCity.id) : null
                failed: detailStore.failed
                useFahrenheit: store.useFahrenheit
                use24Hour: store.use24Hour
                foreground: root.foreground
                fontFamily: root.fontFamily
              }

              PanelSeparator {
                foreground: root.foreground
              }

              WorldClock.KeyHints {
                width: parent.width
                foreground: root.foreground
                fontFamily: root.fontFamily
                hints: root.showingDetail ? [
                  { key: "h l", action: "previous/next city" },
                  { key: "Alt+T", action: "°F/°C" },
                  { key: "t", action: "12/24 hours" },
                  { key: "r", action: "refresh" },
                  { key: "Esc", action: "all cities" }
                ] : [
                  { key: "1-9", action: "city details" },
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
