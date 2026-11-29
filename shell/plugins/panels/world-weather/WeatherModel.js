.import "../weather/Model.js" as Conditions

var CONDITIONS = [
  { codes: [0], label: "Clear" },
  { codes: [1], label: "Mostly clear" },
  { codes: [2], label: "Partly cloudy" },
  { codes: [3], label: "Overcast" },
  { codes: [45, 48], label: "Fog" },
  { codes: [51, 53, 55, 56, 57], label: "Drizzle" },
  { codes: [61, 63, 65, 66, 67], label: "Rain" },
  { codes: [80, 81, 82], label: "Showers" },
  { codes: [71, 73, 75, 77, 85, 86], label: "Snow" },
  { codes: [95, 96, 99], label: "Thunderstorm" }
]

var DAY_NAMES = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

function cityId(city) {
  return Number(city.latitude).toFixed(2) + "," + Number(city.longitude).toFixed(2)
}

function forecastUrl(cities) {
  return "https://api.open-meteo.com/v1/forecast"
    + "?latitude=" + cities.map(function(city) { return Number(city.latitude).toFixed(2) }).join(",")
    + "&longitude=" + cities.map(function(city) { return Number(city.longitude).toFixed(2) }).join(",")
    + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day,precipitation"
    + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
    + "&forecast_days=4&timezone=auto"
}

function valueAt(list, index) {
  return list && index < list.length ? list[index] : null
}

function parseReport(report) {
  var current = report && report.current ? report.current : null
  var daily = report && report.daily ? report.daily : null
  if (!current || typeof current.temperature_2m !== "number") return null

  var days = []
  var times = daily && daily.time ? daily.time : []
  for (var i = 1; i < times.length && days.length < 3; i++) {
    days.push({
      date: times[i],
      code: valueAt(daily.weather_code, i),
      high: valueAt(daily.temperature_2m_max, i),
      low: valueAt(daily.temperature_2m_min, i)
    })
  }

  return {
    temperature: current.temperature_2m,
    feelsLike: current.apparent_temperature,
    humidity: current.relative_humidity_2m,
    wind: current.wind_speed_10m,
    precipitation: current.precipitation,
    code: current.weather_code,
    isDay: current.is_day !== 0,
    high: daily ? valueAt(daily.temperature_2m_max, 0) : null,
    low: daily ? valueAt(daily.temperature_2m_min, 0) : null,
    rainChance: daily ? valueAt(daily.precipitation_probability_max, 0) : null,
    sunrise: daily ? valueAt(daily.sunrise, 0) : null,
    sunset: daily ? valueAt(daily.sunset, 0) : null,
    days: days
  }
}

function parseForecasts(raw, cities) {
  var reports = []
  try {
    var data = JSON.parse(String(raw || ""))
    reports = Array.isArray(data) ? data : [data]
  } catch (error) {
    return {}
  }
  var forecasts = {}
  for (var i = 0; i < reports.length && i < cities.length; i++) {
    var parsed = parseReport(reports[i])
    if (parsed) forecasts[cityId(cities[i])] = parsed
  }
  return forecasts
}

function conditionLabel(code) {
  var number = parseInt(code, 10)
  for (var i = 0; i < CONDITIONS.length; i++)
    if (CONDITIONS[i].codes.indexOf(number) !== -1) return CONDITIONS[i].label
  return "Unknown"
}

function conditionIcon(code, isDay) {
  return Conditions.iconForOpenMeteoCode(code, isDay === false)
}

function temperature(celsius, useFahrenheit) {
  if (typeof celsius !== "number" || isNaN(celsius)) return "--"
  return Math.round(useFahrenheit ? celsius * 9 / 5 + 32 : celsius) + "°"
}

function wind(kilometersPerHour, useImperial) {
  if (typeof kilometersPerHour !== "number") return "--"
  return useImperial ? Math.round(kilometersPerHour * 0.621371) + " mph" : Math.round(kilometersPerHour) + " km/h"
}

function percent(value) {
  return typeof value === "number" ? Math.round(value) + "%" : "--"
}

function precipitation(millimeters, useImperial) {
  if (typeof millimeters !== "number") return "--"
  return useImperial ? (millimeters / 25.4).toFixed(2) + " in" : millimeters.toFixed(1) + " mm"
}

function clockTime(isoText, use24Hour) {
  var match = /T(\d{2}):(\d{2})/.exec(String(isoText || ""))
  if (!match) return "--"
  var hours = parseInt(match[1], 10)
  if (use24Hour) return match[1] + ":" + match[2]
  return (hours % 12 === 0 ? 12 : hours % 12) + ":" + match[2] + (hours < 12 ? " AM" : " PM")
}

function shortDay(dateText) {
  var date = new Date(String(dateText || "") + "T12:00:00")
  return isNaN(date.getTime()) ? "" : DAY_NAMES[date.getDay()]
}
