import QtQuick
import Quickshell.Io
import "Model.js" as Model

Item {
  id: root

  property var cities: []
  property var zoneOffsets: ({})
  property var temperatures: ({})
  property var searchResults: []
  property bool searching: false

  property string pendingQuery: ""
  property string activeQuery: ""
  property string lastCityKey: ""
  property bool zonesStale: false
  property real temperaturesFetchedAt: 0

  readonly property int temperatureLifetimeMs: 20 * 60 * 1000

  function cityKey() {
    return cities.map(function(city) { return Model.cityId(city) + "@" + city.zone }).join(";")
  }

  function refreshZones() {
    var zones = Model.zonesOf(cities)
    if (zones.length === 0) return
    if (zoneProcess.running) {
      zonesStale = true
      return
    }
    zonesStale = false
    zoneProcess.command = Model.zoneProbeCommand(zones)
    zoneProcess.running = true
  }

  function refreshTemperatures(force) {
    if (cities.length === 0 || temperatureProcess.running) return
    if (!force && Date.now() - temperaturesFetchedAt < temperatureLifetimeMs) return
    temperatureProcess.requestedCities = cities.slice()
    temperatureProcess.command = ["curl", "-fsS", "--max-time", "8", Model.temperatureUrl(cities)]
    temperatureProcess.running = true
  }

  function refreshAll() {
    refreshZones()
    refreshTemperatures(false)
  }

  function search(text) {
    pendingQuery = text
    if (text.length < 2) {
      searchDelay.stop()
      searchResults = []
      searching = false
      return
    }
    searching = true
    searchDelay.restart()
  }

  function startSearch() {
    if (searchProcess.running || pendingQuery.length < 2) return
    activeQuery = pendingQuery
    searchProcess.command = ["curl", "-fsS", "--max-time", "8", Model.searchUrl(activeQuery)]
    searchProcess.running = true
  }

  onCitiesChanged: {
    var key = cityKey()
    if (key === lastCityKey) return
    lastCityKey = key
    refreshZones()
    refreshTemperatures(true)
  }

  Process {
    id: zoneProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = Model.parseZoneOffsets(text)
        var merged = {}
        for (var known in root.zoneOffsets) merged[known] = root.zoneOffsets[known]
        for (var zone in parsed) merged[zone] = parsed[zone]
        root.zoneOffsets = merged
      }
    }
    onExited: if (root.zonesStale) Qt.callLater(root.refreshZones)
  }

  Process {
    id: temperatureProcess

    property var requestedCities: []

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = Model.parseTemperatures(text, temperatureProcess.requestedCities)
        if (Object.keys(parsed).length === 0) return
        root.temperatures = parsed
        root.temperaturesFetchedAt = Date.now()
      }
    }
  }

  Process {
    id: searchProcess
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (root.pendingQuery.length >= 2) root.searchResults = Model.parseSearchResults(text)
        if (root.pendingQuery !== root.activeQuery) Qt.callLater(root.startSearch)
        else root.searching = false
      }
    }
  }

  Timer {
    id: searchDelay
    interval: 300
    onTriggered: root.startSearch()
  }

  Timer {
    interval: 60 * 60 * 1000
    running: true
    repeat: true
    onTriggered: root.refreshZones()
  }

  Timer {
    interval: root.temperatureLifetimeMs
    running: true
    repeat: true
    onTriggered: root.refreshTemperatures(true)
  }
}
