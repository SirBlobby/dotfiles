import QtQuick
import Quickshell.Io
import "../world-clock" as WorldClock
import "WeatherModel.js" as WeatherModel

Item {
  id: root
  visible: false

  property var legacySettings: null
  property var forecasts: ({})
  property real fetchedAt: 0
  property string requestedKey: ""

  property alias clock: clockStore
  readonly property var cities: clockStore.cities
  readonly property var cityViews: clockStore.cityViews
  readonly property bool useFahrenheit: clockStore.useFahrenheit
  readonly property bool use24Hour: clockStore.use24Hour
  readonly property int refreshMinutes: 15
  readonly property string cityKey: cities.map(WeatherModel.cityId).join(";")

  function refresh(force) {
    clockStore.refresh()
    if (force || Date.now() - root.fetchedAt > root.refreshMinutes * 60000 || root.requestedKey !== root.cityKey) fetch()
  }

  function fetch() {
    if (root.cities.length === 0 || forecastProcess.running) return
    forecastProcess.requestedCities = root.cities.slice()
    root.requestedKey = root.cityKey
    forecastProcess.command = ["curl", "-fsS", "--max-time", "10", WeatherModel.forecastUrl(forecastProcess.requestedCities)]
    forecastProcess.running = true
  }

  function forecastFor(cityId) {
    return root.forecasts[cityId] || null
  }

  onCityKeyChanged: fetch()

  WorldClock.WorldClockStore {
    id: clockStore
    legacySettings: root.legacySettings
  }

  Process {
    id: forecastProcess

    property var requestedCities: []

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = WeatherModel.parseForecasts(text, forecastProcess.requestedCities)
        if (Object.keys(parsed).length === 0) return
        root.forecasts = parsed
        root.fetchedAt = Date.now()
      }
    }
  }

  Timer {
    interval: root.refreshMinutes * 60000
    running: true
    repeat: true
    onTriggered: root.fetch()
  }
}
