.import "WeatherModel.js" as WeatherModel

var COMPASS_POINTS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

function detailUrl(city) {
  return "https://api.open-meteo.com/v1/forecast"
    + "?latitude=" + Number(city.latitude).toFixed(2)
    + "&longitude=" + Number(city.longitude).toFixed(2)
    + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,dew_point_2m,pressure_msl,cloud_cover,visibility,wind_speed_10m,wind_direction_10m,wind_gusts_10m,uv_index,weather_code,is_day,precipitation"
    + "&hourly=temperature_2m,precipitation_probability,weather_code,is_day,wind_speed_10m"
    + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,precipitation_sum,sunrise,sunset,uv_index_max,wind_speed_10m_max"
    + "&forecast_hours=24&forecast_days=7&timezone=auto"
}

function valueAt(list, index) {
  return WeatherModel.valueAt(list, index)
}

function parseHours(hourly) {
  var hours = []
  var times = hourly && hourly.time ? hourly.time : []
  for (var i = 0; i < times.length; i++) {
    hours.push({
      time: times[i],
      temperature: valueAt(hourly.temperature_2m, i),
      rainChance: valueAt(hourly.precipitation_probability, i),
      code: valueAt(hourly.weather_code, i),
      isDay: valueAt(hourly.is_day, i) !== 0,
      wind: valueAt(hourly.wind_speed_10m, i)
    })
  }
  return hours
}

function parseDays(daily) {
  var days = []
  var times = daily && daily.time ? daily.time : []
  for (var i = 0; i < times.length; i++) {
    days.push({
      date: times[i],
      code: valueAt(daily.weather_code, i),
      high: valueAt(daily.temperature_2m_max, i),
      low: valueAt(daily.temperature_2m_min, i),
      rainChance: valueAt(daily.precipitation_probability_max, i),
      rainTotal: valueAt(daily.precipitation_sum, i),
      sunrise: valueAt(daily.sunrise, i),
      sunset: valueAt(daily.sunset, i),
      uvMax: valueAt(daily.uv_index_max, i),
      windMax: valueAt(daily.wind_speed_10m_max, i)
    })
  }
  return days
}

function parseDetail(raw) {
  var report = null
  try {
    report = JSON.parse(String(raw || ""))
  } catch (error) {
    return null
  }
  var current = report && report.current ? report.current : null
  if (!current || typeof current.temperature_2m !== "number") return null

  return {
    current: {
      temperature: current.temperature_2m,
      feelsLike: current.apparent_temperature,
      humidity: current.relative_humidity_2m,
      dewPoint: current.dew_point_2m,
      pressure: current.pressure_msl,
      cloudCover: current.cloud_cover,
      visibility: current.visibility,
      wind: current.wind_speed_10m,
      windDirection: current.wind_direction_10m,
      gusts: current.wind_gusts_10m,
      uvIndex: current.uv_index,
      precipitation: current.precipitation,
      code: current.weather_code,
      isDay: current.is_day !== 0
    },
    hours: parseHours(report.hourly),
    days: parseDays(report.daily)
  }
}

function compass(degrees) {
  if (typeof degrees !== "number") return ""
  return COMPASS_POINTS[Math.round(((degrees % 360) + 360) % 360 / 45) % 8]
}

function windWithDirection(kilometersPerHour, degrees, useImperial) {
  var direction = compass(degrees)
  var speed = WeatherModel.wind(kilometersPerHour, useImperial)
  return direction ? speed + " " + direction : speed
}

function uvLabel(index) {
  if (typeof index !== "number") return "--"
  var rounded = Math.round(index)
  if (rounded <= 2) return rounded + " Low"
  if (rounded <= 5) return rounded + " Moderate"
  if (rounded <= 7) return rounded + " High"
  if (rounded <= 10) return rounded + " Very high"
  return rounded + " Extreme"
}

function pressure(hectopascals, useImperial) {
  if (typeof hectopascals !== "number") return "--"
  return useImperial ? (hectopascals * 0.02953).toFixed(2) + " inHg" : Math.round(hectopascals) + " hPa"
}

function visibility(meters, useImperial) {
  if (typeof meters !== "number") return "--"
  var kilometers = meters / 1000
  if (useImperial) return (kilometers * 0.621371).toFixed(kilometers < 16 ? 1 : 0) + " mi"
  return kilometers.toFixed(kilometers < 10 ? 1 : 0) + " km"
}

function hourLabel(isoText, index, use24Hour) {
  if (index === 0) return "Now"
  var match = /T(\d{2}):/.exec(String(isoText || ""))
  if (!match) return "--"
  if (use24Hour) return match[1]
  var hours = parseInt(match[1], 10)
  return (hours % 12 === 0 ? 12 : hours % 12) + (hours < 12 ? "a" : "p")
}

function dayLabel(dateText, index) {
  if (index === 0) return "Today"
  return WeatherModel.shortDay(dateText)
}

function valueRange(items, lowKey, highKey) {
  var lowest = Infinity
  var highest = -Infinity
  for (var i = 0; i < items.length; i++) {
    if (typeof items[i][lowKey] === "number") lowest = Math.min(lowest, items[i][lowKey])
    if (typeof items[i][highKey] === "number") highest = Math.max(highest, items[i][highKey])
  }
  if (!isFinite(lowest) || !isFinite(highest)) return { low: 0, high: 1 }
  return { low: lowest, high: Math.max(highest, lowest + 1) }
}
