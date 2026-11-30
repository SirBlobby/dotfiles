.pragma library

var MILLISECONDS_PER_DAY = 86400000
var JULIAN_UNIX_EPOCH = 2440587.5
var JULIAN_2000 = 2451545.0
var AXIAL_TILT = 23.4397
var HORIZON_ANGLE = -0.833

function radians(degrees) {
  return degrees * Math.PI / 180
}

function degrees(radiansValue) {
  return radiansValue * 180 / Math.PI
}

function julianToMs(julian) {
  return (julian - JULIAN_UNIX_EPOCH) * MILLISECONDS_PER_DAY
}

function cityMidnightMs(nowMs, offsetSeconds) {
  var localDay = Math.floor((nowMs / 1000 + offsetSeconds) / 86400)
  return (localDay * 86400 - offsetSeconds) * 1000
}

function sunEvents(nowMs, latitude, longitude, offsetSeconds) {
  var midnight = cityMidnightMs(nowMs, offsetSeconds)
  var noonJulian = (midnight + MILLISECONDS_PER_DAY / 2) / MILLISECONDS_PER_DAY + JULIAN_UNIX_EPOCH
  var dayNumber = Math.round(noonJulian - JULIAN_2000 + longitude / 360)
  var meanNoon = dayNumber - longitude / 360
  var anomaly = (357.5291 + 0.98560028 * meanNoon) % 360
  var anomalyRadians = radians(anomaly)
  var center = 1.9148 * Math.sin(anomalyRadians) + 0.02 * Math.sin(2 * anomalyRadians) + 0.0003 * Math.sin(3 * anomalyRadians)
  var eclipticLongitude = radians((anomaly + center + 180 + 102.9372) % 360)
  var transit = JULIAN_2000 + meanNoon + 0.0053 * Math.sin(anomalyRadians) - 0.0069 * Math.sin(2 * eclipticLongitude)
  var declination = Math.asin(Math.sin(eclipticLongitude) * Math.sin(radians(AXIAL_TILT)))
  var latitudeRadians = radians(latitude)
  var hourAngleCosine = (Math.sin(radians(HORIZON_ANGLE)) - Math.sin(latitudeRadians) * Math.sin(declination))
    / (Math.cos(latitudeRadians) * Math.cos(declination))
  if (hourAngleCosine > 1) return { polar: "night", sunrise: null, sunset: null, noon: julianToMs(transit) }
  if (hourAngleCosine < -1) return { polar: "day", sunrise: null, sunset: null, noon: julianToMs(transit) }
  var hourAngle = degrees(Math.acos(hourAngleCosine))
  return {
    polar: "",
    sunrise: julianToMs(transit - hourAngle / 360),
    sunset: julianToMs(transit + hourAngle / 360),
    noon: julianToMs(transit)
  }
}

function durationText(milliseconds) {
  var minutes = Math.max(0, Math.round(milliseconds / 60000))
  var hours = Math.floor(minutes / 60)
  return hours > 0 ? hours + "h " + (minutes % 60) + "m" : minutes + "m"
}

function summary(events, nowMs) {
  if (events.polar === "day") return "Sun up all day"
  if (events.polar === "night") return "Sun down all day"
  if (nowMs < events.sunrise) return "Sunrise in " + durationText(events.sunrise - nowMs)
  if (nowMs < events.sunset) return "Sunset in " + durationText(events.sunset - nowMs)
  return durationText(events.sunset - events.sunrise) + " of daylight"
}

function dayFraction(events, nowMs, offsetSeconds) {
  var midnight = cityMidnightMs(nowMs, offsetSeconds)
  return {
    rise: events.sunrise ? (events.sunrise - midnight) / MILLISECONDS_PER_DAY : (events.polar === "day" ? 0 : 0.5),
    set: events.sunset ? (events.sunset - midnight) / MILLISECONDS_PER_DAY : (events.polar === "day" ? 1 : 0.5),
    now: (nowMs - midnight) / MILLISECONDS_PER_DAY
  }
}
