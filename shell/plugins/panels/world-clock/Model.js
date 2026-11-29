var SECONDS_PER_DAY = 86400
var MAX_PEOPLE = 12

var CALL_GOOD = "good"
var CALL_MAYBE = "maybe"
var CALL_ASLEEP = "asleep"

function trimmed(value) {
  return String(value === undefined || value === null ? "" : value).replace(/^\s+|\s+$/g, "")
}

function padTwo(number) {
  return number < 10 ? "0" + number : String(number)
}

function cityId(city) {
  if (!city) return ""
  return Number(city.latitude).toFixed(2) + "," + Number(city.longitude).toFixed(2)
}

function isList(value) {
  return !!value && typeof value === "object" && typeof value.length === "number"
}

function normalizedPeople(value) {
  var names = isList(value) ? value : String(value === undefined || value === null ? "" : value).split(",")
  var people = []
  var seen = {}
  for (var i = 0; i < names.length && people.length < MAX_PEOPLE; i++) {
    var name = trimmed(names[i])
    var key = name.toLowerCase()
    if (name === "" || seen[key]) continue
    seen[key] = true
    people.push(name)
  }
  return people
}

function normalizedCity(value) {
  if (!value || typeof value !== "object") return null
  var latitude = parseFloat(value.latitude)
  var longitude = parseFloat(value.longitude)
  var name = trimmed(value.name)
  var zone = trimmed(value.zone)
  if (isNaN(latitude) || isNaN(longitude) || name === "" || zone.indexOf("/") === -1) return null
  return {
    name: name,
    region: trimmed(value.region),
    zone: zone,
    latitude: latitude,
    longitude: longitude,
    people: normalizedPeople(value.people)
  }
}

function normalizedCities(value) {
  var cities = []
  var seen = {}
  var list = isList(value) ? value : []
  for (var i = 0; i < list.length; i++) {
    var city = normalizedCity(list[i])
    if (!city) continue
    var id = cityId(city)
    if (seen[id]) continue
    seen[id] = true
    cities.push(city)
  }
  return cities
}

function findCity(cities, id) {
  for (var i = 0; i < cities.length; i++) if (cityId(cities[i]) === id) return cities[i]
  return null
}

function withCity(cities, city) {
  var added = normalizedCity(city)
  if (!added || findCity(cities, cityId(added))) return cities.slice()
  return cities.concat([added])
}

function withoutCity(cities, id) {
  return cities.filter(function(city) { return cityId(city) !== id })
}

function withPeople(cities, id, people) {
  return cities.map(function(city) {
    if (cityId(city) !== id) return city
    var copy = normalizedCity(city)
    copy.people = normalizedPeople(people)
    return copy
  })
}

function zonesOf(cities) {
  var zones = []
  for (var i = 0; i < cities.length; i++) if (zones.indexOf(cities[i].zone) === -1) zones.push(cities[i].zone)
  return zones
}

function parseZoneOffsets(raw) {
  var offsets = {}
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var parts = lines[i].split("|")
    if (parts.length < 3) continue
    var match = /^([+-])(\d{2})(\d{2})$/.exec(trimmed(parts[2]))
    if (!match) continue
    var sign = match[1] === "-" ? -1 : 1
    offsets[trimmed(parts[0])] = {
      seconds: sign * (parseInt(match[2], 10) * 3600 + parseInt(match[3], 10) * 60),
      abbreviation: trimmed(parts[1])
    }
  }
  return offsets
}

function zoneProbeCommand(zones) {
  return ["bash", "-c", "for zone in \"$@\"; do TZ=\"$zone\" date \"+$zone|%Z|%z\"; done", "world-clock"].concat(zones)
}

function searchUrl(query) {
  return "https://geocoding-api.open-meteo.com/v1/search?count=8&language=en&format=json&name=" + encodeURIComponent(query)
}

function parseSearchResults(raw) {
  try {
    var results = JSON.parse(String(raw || "{}")).results || []
    var places = []
    for (var i = 0; i < results.length; i++) {
      var place = normalizedCity({
        name: results[i].name,
        region: [results[i].admin1, results[i].country].filter(function(part) { return !!part }).join(", "),
        zone: results[i].timezone,
        latitude: results[i].latitude,
        longitude: results[i].longitude
      })
      if (place) places.push(place)
    }
    return places
  } catch (error) {
    return []
  }
}

function temperatureUrl(cities) {
  return "https://api.open-meteo.com/v1/forecast?current=temperature_2m&forecast_days=1"
    + "&latitude=" + cities.map(function(city) { return city.latitude.toFixed(2) }).join(",")
    + "&longitude=" + cities.map(function(city) { return city.longitude.toFixed(2) }).join(",")
}

function parseTemperatures(raw, cities) {
  var temperatures = {}
  var reports = []
  try {
    var data = JSON.parse(String(raw || ""))
    reports = Array.isArray(data) ? data : [data]
  } catch (error) {
    return temperatures
  }
  for (var i = 0; i < reports.length && i < cities.length; i++) {
    var current = reports[i] && reports[i].current
    if (current && typeof current.temperature_2m === "number")
      temperatures[cityId(cities[i])] = current.temperature_2m
  }
  return temperatures
}

function systemOffsetSeconds(now) {
  return -now.getTimezoneOffset() * 60
}

function cityClock(nowMs, offsetSeconds) {
  var shifted = new Date(nowMs + offsetSeconds * 1000)
  return {
    hours: shifted.getUTCHours(),
    minutes: shifted.getUTCMinutes(),
    day: Math.floor((nowMs / 1000 + offsetSeconds) / SECONDS_PER_DAY),
    date: shifted
  }
}

function formatClock(clock, use24Hour) {
  if (!clock) return "--:--"
  var minutes = padTwo(clock.minutes)
  if (use24Hour) return padTwo(clock.hours) + ":" + minutes
  var hours = clock.hours % 12 === 0 ? 12 : clock.hours % 12
  return hours + ":" + minutes + (clock.hours < 12 ? " AM" : " PM")
}

function dayLabel(cityDay, homeDay) {
  var difference = cityDay - homeDay
  if (difference === 0) return "Today"
  if (difference === 1) return "Tomorrow"
  if (difference === -1) return "Yesterday"
  return (difference > 0 ? "+" : "") + difference + " days"
}

function offsetLabel(offsetSeconds, homeOffsetSeconds) {
  var difference = offsetSeconds - homeOffsetSeconds
  if (difference === 0) return "Same time"
  var absolute = Math.abs(difference)
  var hours = Math.floor(absolute / 3600)
  var minutes = Math.round((absolute % 3600) / 60)
  return (difference > 0 ? "+" : "-") + hours + (minutes > 0 ? ":" + padTwo(minutes) : "") + "h"
}

function callAdvice(hours) {
  if (hours >= 9 && hours < 21) return { status: CALL_GOOD, label: "Good time to call" }
  if (hours >= 7 && hours < 9) return { status: CALL_MAYBE, label: "Early, maybe text" }
  if (hours >= 21 && hours < 23) return { status: CALL_MAYBE, label: "Late, maybe text" }
  return { status: CALL_ASLEEP, label: "Probably asleep" }
}

function formatTemperature(celsius, useFahrenheit) {
  if (typeof celsius !== "number" || isNaN(celsius)) return ""
  var value = useFahrenheit ? celsius * 9 / 5 + 32 : celsius
  return Math.round(value) + (useFahrenheit ? "°F" : "°C")
}

function defaultUse24Hour(timeFormat) {
  return !/a|AP/i.test(String(timeFormat || ""))
}

function defaultUseFahrenheit(localeName) {
  return /^(en[_-](US|LR)|my)($|[_.-])/.test(String(localeName || ""))
}

var DAY_NAMES = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
var MONTH_NAMES = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

function formatLongDate(clock) {
  if (!clock) return ""
  return DAY_NAMES[clock.date.getUTCDay()] + " " + clock.date.getUTCDate() + " " + MONTH_NAMES[clock.date.getUTCMonth()]
}

function cityView(city, context) {
  var id = cityId(city)
  var offset = context.offsets[city.zone]
  var clock = offset ? cityClock(context.nowMs, offset.seconds) : null
  var advice = clock ? callAdvice(clock.hours) : { status: "", label: "" }
  return {
    id: id,
    name: city.name,
    region: city.region,
    people: city.people,
    latitude: city.latitude,
    longitude: city.longitude,
    home: id === context.homeId,
    time: formatClock(clock, context.use24Hour),
    hour: clock ? clock.hours + clock.minutes / 60 : -1,
    day: clock ? dayLabel(clock.day, context.homeDay) : "",
    offset: offset ? offsetLabel(offset.seconds, context.homeOffsetSeconds) : "",
    abbreviation: offset ? offset.abbreviation : "",
    temperature: formatTemperature(context.temperatures[id], context.useFahrenheit),
    status: advice.status,
    advice: advice.label
  }
}

function legacyEntry(shellConfig) {
  var layout = shellConfig && shellConfig.bar && shellConfig.bar.layout ? shellConfig.bar.layout : {}
  var sections = ["left", "center", "right"]
  for (var s = 0; s < sections.length; s++) {
    var entries = isList(layout[sections[s]]) ? layout[sections[s]] : []
    for (var i = 0; i < entries.length; i++) {
      var entry = entries[i]
      if (!entry || entry.id !== "blob.world-clock" || !isList(entry.cities)) continue
      var copy = {}
      for (var key in entry) if (key !== "id") copy[key] = entry[key]
      return copy
    }
  }
  return null
}

function orderedCities(cities, homeId, offsets) {
  var home = findCity(cities, homeId)
  var others = withoutCity(cities, homeId)
  others.sort(function(first, second) {
    var firstOffset = offsets[first.zone] ? offsets[first.zone].seconds : 0
    var secondOffset = offsets[second.zone] ? offsets[second.zone].seconds : 0
    return firstOffset - secondOffset
  })
  return home ? [home].concat(others) : others
}

if (typeof module !== "undefined") {
  module.exports = {
    cityId: cityId,
    normalizedPeople: normalizedPeople,
    normalizedCity: normalizedCity,
    normalizedCities: normalizedCities,
    findCity: findCity,
    withCity: withCity,
    withoutCity: withoutCity,
    withPeople: withPeople,
    zonesOf: zonesOf,
    parseZoneOffsets: parseZoneOffsets,
    zoneProbeCommand: zoneProbeCommand,
    searchUrl: searchUrl,
    parseSearchResults: parseSearchResults,
    temperatureUrl: temperatureUrl,
    parseTemperatures: parseTemperatures,
    systemOffsetSeconds: systemOffsetSeconds,
    cityClock: cityClock,
    formatClock: formatClock,
    dayLabel: dayLabel,
    offsetLabel: offsetLabel,
    callAdvice: callAdvice,
    formatTemperature: formatTemperature,
    defaultUse24Hour: defaultUse24Hour,
    defaultUseFahrenheit: defaultUseFahrenheit,
    formatLongDate: formatLongDate,
    cityView: cityView,
    legacyEntry: legacyEntry,
    orderedCities: orderedCities
  }
}

function formatShift(minutes) {
  if (!minutes) return "Now"
  var sign = minutes > 0 ? "+" : "\u2212"
  var total = Math.abs(minutes)
  var hours = Math.floor(total / 60)
  var rest = total % 60
  var parts = []
  if (hours > 0) parts.push(hours + "h")
  if (rest > 0) parts.push(rest + "m")
  return sign + parts.join(" ")
}
