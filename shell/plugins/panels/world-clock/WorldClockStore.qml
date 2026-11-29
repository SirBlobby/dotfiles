import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "Model.js" as Model
import "Places.js" as Places

Item {
  id: root
  visible: false

  property var legacySettings: null
  property var settings: ({})
  property bool fileMissing: false
  property int shiftMinutes: 0
  readonly property bool shifted: shiftMinutes !== 0
  property date now: new Date(clock.date.getTime() + shiftMinutes * 60000)

  property alias places: placeData
  readonly property var cities: Model.normalizedCities(setting("cities", []))
  readonly property string homeId: String(setting("home", ""))
  readonly property var homeCity: Model.findCity(cities, homeId)
  readonly property bool use24Hour: setting("use24Hour", Model.defaultUse24Hour(Qt.locale().timeFormat(Locale.ShortFormat))) === true
  readonly property bool useFahrenheit: setting("useFahrenheit", Model.defaultUseFahrenheit(Qt.locale().name)) === true
  readonly property var statusColors: ({ good: Colors.accent, maybe: Colors.magenta, asleep: Colors.muted })

  readonly property int homeOffsetSeconds: homeCity && placeData.zoneOffsets[homeCity.zone]
    ? placeData.zoneOffsets[homeCity.zone].seconds
    : Model.systemOffsetSeconds(now)
  readonly property var homeClock: Model.cityClock(now.getTime(), homeOffsetSeconds)
  readonly property string homeTime: Model.formatClock(homeClock, use24Hour)
  readonly property string homeDate: Model.formatLongDate(homeClock)
  readonly property string homeTemperature: Model.formatTemperature(placeData.temperatures[homeId], useFahrenheit)
  readonly property var cityViews: buildCityViews()
  readonly property var homeView: cityViews.length > 0 && cityViews[0].home ? cityViews[0] : null
  readonly property int peopleCount: cities.reduce(function(total, city) { return total + city.people.length }, 0)

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function statusColor(status) {
    return statusColors[status] || Colors.muted
  }

  function shiftBy(minutes) {
    root.shiftMinutes = Math.max(-720, Math.min(720, root.shiftMinutes + minutes))
  }

  function resetShift() {
    root.shiftMinutes = 0
  }

  function refresh() {
    stateFile.reload()
    placeData.refreshAll()
  }

  function persist(values) {
    var next = {}
    for (var existing in root.settings) next[existing] = root.settings[existing]
    for (var key in values) next[key] = values[key]
    root.settings = next
    root.fileMissing = false
    stateFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  function applyFile(raw) {
    var parsed = null
    try {
      parsed = JSON.parse(String(raw || ""))
    } catch (error) {
      parsed = null
    }
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      root.fileMissing = false
      root.settings = parsed
      return
    }
    root.fileMissing = true
    migrateLegacy()
  }

  function migrateLegacy() {
    if (root.fileMissing && root.legacySettings) persist(root.legacySettings)
  }

  function buildCityViews() {
    var context = {
      nowMs: root.now.getTime(),
      offsets: placeData.zoneOffsets,
      temperatures: placeData.temperatures,
      homeId: root.homeId,
      homeOffsetSeconds: root.homeOffsetSeconds,
      homeDay: root.homeClock.day,
      use24Hour: root.use24Hour,
      useFahrenheit: root.useFahrenheit
    }
    return Model.orderedCities(root.cities, root.homeId, placeData.zoneOffsets).map(function(city) {
      return Model.cityView(city, context)
    })
  }

  function globeMarkers() {
    var saved = {}
    var markers = root.cityViews.map(function(view) {
      saved[view.id] = true
      return { id: view.id, name: view.name, latitude: view.latitude, longitude: view.longitude, saved: true, home: view.home, color: root.statusColor(view.status) }
    })
    for (var i = 0; i < Places.GLOBE_CITIES.length; i++) {
      var place = Places.GLOBE_CITIES[i]
      var id = Model.cityId(place)
      if (saved[id]) continue
      markers.push({ id: id, name: place.name, latitude: place.latitude, longitude: place.longitude, saved: false, home: false, color: "" })
    }
    return markers
  }

  function placeFor(id) {
    var city = Model.findCity(root.cities, id)
    if (city) return city
    for (var i = 0; i < Places.GLOBE_CITIES.length; i++)
      if (Model.cityId(Places.GLOBE_CITIES[i]) === id) return Places.GLOBE_CITIES[i]
    return null
  }

  function setHome(id) {
    var city = placeFor(id)
    if (!city) return null
    persist({ cities: Model.withCity(root.cities, city), home: id })
    return city
  }

  function addPlace(place) {
    persist({ cities: Model.withCity(root.cities, place) })
  }

  function removeCity(id) {
    var values = { cities: Model.withoutCity(root.cities, id) }
    if (id === root.homeId) values.home = ""
    persist(values)
  }

  function setPeople(id, text) {
    persist({ cities: Model.withPeople(root.cities, id, Model.normalizedPeople(text)) })
  }

  function toggle24Hour() {
    persist({ use24Hour: !root.use24Hour })
  }

  function toggleTemperatureUnit() {
    persist({ useFahrenheit: !root.useFahrenheit })
  }

  onLegacySettingsChanged: migrateLegacy()

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  PlaceData {
    id: placeData
    cities: root.cities
  }

  FileView {
    id: stateFile
    path: Quickshell.env("HOME") + "/.local/state/blob/settings/world-clock.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.applyFile(text())
    onLoadFailed: root.applyFile("")
  }
}
