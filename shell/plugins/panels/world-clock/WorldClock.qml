import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "Model.js" as Model

Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property var targetScreen: null
  property int cursorIndex: -1
  property string editingCityId: ""

  readonly property string pluginId: (manifest && manifest.id) || "blob.world-clock"
  readonly property color foreground: Colors.popups.text
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string fontFamily: Style.font.family
  readonly property bool typing: search.typing || editingCityId !== ""
  readonly property string summaryText: {
    var parts = [store.cities.length + (store.cities.length === 1 ? " city" : " cities")]
    if (store.peopleCount > 0) parts.push(store.peopleCount + (store.peopleCount === 1 ? " person" : " people"))
    if (store.homeCity) parts.push("Here is " + store.homeTime + " in " + store.homeCity.name)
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
    store.resetShift()
    store.refresh()
    if (store.homeCity) globe.faceToward(store.homeCity.latitude, store.homeCity.longitude)
    focusKeys()
  }

  function close() {
    root.opened = false
    root.editingCityId = ""
    search.clear()
  }

  function dismiss() {
    close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  function focusKeys() {
    Qt.callLater(function() { if (keyCatcher) keyCatcher.forceActiveFocus() })
  }

  function setHome(id) {
    var city = store.setHome(id)
    if (city) globe.faceToward(city.latitude, city.longitude)
  }

  function addPlace(place) {
    store.addPlace(place)
    search.clear()
    globe.faceToward(place.latitude, place.longitude)
    focusKeys()
  }

  function removeCity(id) {
    store.removeCity(id)
    root.cursorIndex = Math.min(root.cursorIndex, store.cities.length - 2)
  }

  function commitPeople(id, text) {
    store.setPeople(id, text)
    stopEditingPeople()
  }

  function stopEditingPeople() {
    root.editingCityId = ""
    focusKeys()
  }

  function moveCursor(step) {
    if (store.cityViews.length === 0) return
    root.cursorIndex = Math.max(0, Math.min(store.cityViews.length - 1, root.cursorIndex + step))
  }

  function cursorCityId() {
    return root.cursorIndex >= 0 && root.cursorIndex < store.cityViews.length ? store.cityViews[root.cursorIndex].id : ""
  }

  function handleTextKey(text) {
    var cityId = cursorCityId()
    if (text === "t" || text === "T") store.toggle24Hour()
    else if (text === "/" || text === "a" || text === "+") search.focusField()
    else if ((text === "p" || text === "P") && cityId !== "") root.editingCityId = cityId
    else if (text === "[") store.shiftBy(-60)
    else if (text === "]") store.shiftBy(60)
    else if (text === "{") store.shiftBy(-15)
    else if (text === "}") store.shiftBy(15)
    else if (text === "0") store.resetShift()
  }

  WorldClockStore {
    id: store
    legacySettings: Model.legacyEntry(root.shell ? root.shell.shellConfig : null)
  }

  PanelWindow {
    id: window
    visible: root.opened
    screen: root.targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "blob-world-clock"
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
          blocked: root.typing
          onMoveRequested: function(dx, dy) {
            if (dy !== 0) root.moveCursor(dy)
            else globe.spin(dx * 20)
          }
          onActivateRequested: if (root.cursorCityId() !== "") root.setHome(root.cursorCityId())
          onDeleteRequested: if (root.cursorCityId() !== "") root.removeCity(root.cursorCityId())
          onCloseRequested: root.dismiss()
          onTextKey: function(text) { root.handleTextKey(text) }
          onAltKeyPressed: function(key) { if (key === Qt.Key_T) store.toggleTemperatureUnit() }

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
                    text: "󰇧  Clock"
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

              Row {
                id: body
                width: parent.width
                spacing: Style.space(32)

                Column {
                  id: globeColumn
                  anchors.verticalCenter: parent.verticalCenter
                  width: Style.space(460)
                  spacing: Style.space(14)

                  Globe {
                    id: globe
                    width: parent.width
                    height: width
                    markers: store.globeMarkers()
                    now: store.now
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    onMarkerTapped: function(markerId) { root.setHome(markerId) }
                  }

                  GlobeLegend {
                    anchors.horizontalCenter: parent.horizontalCenter
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    statusColors: store.statusColors
                  }
                }

                Column {
                  width: body.width - globeColumn.width - body.spacing
                  spacing: Style.space(14)

                  HomeHeader {
                    width: parent.width
                    home: store.homeView
                    time: store.homeTime
                    date: store.homeDate
                    temperature: store.homeTemperature
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    statusColors: store.statusColors
                  }

                  SunStrip {
                    width: parent.width
                    city: store.homeCity
                    nowMs: store.now.getTime()
                    offsetSeconds: store.homeOffsetSeconds
                    use24Hour: store.use24Hour
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                  }

                  TimeShiftSlider {
                    width: parent.width
                    clockStore: store
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                  }

                  CitySearch {
                    id: search
                    width: parent.width
                    results: store.places.searchResults
                    searching: store.places.searching
                    foreground: root.foreground
                    fontFamily: root.fontFamily
                    onSearchRequested: function(text) { store.places.search(text) }
                    onPlacePicked: function(place) { root.addPlace(place) }
                    onDismissed: root.focusKeys()
                  }

                  Text {
                    visible: store.cityViews.length === 0
                    text: "Tap a city on the globe or search for a place to start."
                    color: root.dimmed
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    font.italic: true
                  }

                  Column {
                    width: parent.width
                    spacing: Style.space(8)

                    Repeater {
                      model: store.cityViews

                      CityRow {
                        required property var modelData
                        required property int index

                        city: modelData
                        selected: index === root.cursorIndex
                        editingPeople: root.editingCityId === modelData.id
                        statusColors: store.statusColors
                        foreground: root.foreground
                        fontFamily: root.fontFamily
                        onHomeRequested: function(cityId) { root.setHome(cityId) }
                        onRemoveRequested: function(cityId) { root.removeCity(cityId) }
                        onPeopleEditRequested: function(cityId) { root.editingCityId = cityId }
                        onPeopleCommitted: function(cityId, peopleText) { root.commitPeople(cityId, peopleText) }
                        onPeopleEditCancelled: root.stopEditingPeople()
                      }
                    }
                  }
                }
              }

              PanelSeparator {
                foreground: root.foreground
              }

              KeyHints {
                width: parent.width
                foreground: root.foreground
                fontFamily: root.fontFamily
              }
            }
          }
        }
      }
    }
  }
}
