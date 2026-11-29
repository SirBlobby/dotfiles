.pragma library

var TOP_LATITUDE = 78
var BOTTOM_LATITUDE = -58
var DOT_SPACING_DEGREES = 2.5

function pointInOutline(longitude, latitude, outline) {
  var inside = false
  for (var i = 0, j = outline.length - 1; i < outline.length; j = i++) {
    var firstLongitude = outline[i][0]
    var firstLatitude = outline[i][1]
    var secondLongitude = outline[j][0]
    var secondLatitude = outline[j][1]
    var crosses = (firstLatitude > latitude) !== (secondLatitude > latitude)
    if (crosses && longitude < (secondLongitude - firstLongitude) * (latitude - firstLatitude) / (secondLatitude - firstLatitude) + firstLongitude)
      inside = !inside
  }
  return inside
}

function landDots(outlines) {
  var dots = []
  for (var latitude = TOP_LATITUDE; latitude >= BOTTOM_LATITUDE; latitude -= DOT_SPACING_DEGREES) {
    for (var longitude = -180; longitude < 180; longitude += DOT_SPACING_DEGREES) {
      for (var i = 0; i < outlines.length; i++) {
        if (pointInOutline(longitude, latitude, outlines[i])) {
          dots.push([longitude, latitude])
          break
        }
      }
    }
  }
  return dots
}

function projectX(longitude, width) {
  return (longitude + 180) / 360 * width
}

function projectY(latitude, height) {
  return (TOP_LATITUDE - latitude) / (TOP_LATITUDE - BOTTOM_LATITUDE) * height
}

function aspectRatio() {
  return 360 / (TOP_LATITUDE - BOTTOM_LATITUDE)
}

function arcControlPoint(fromX, fromY, toX, toY) {
  var middleX = (fromX + toX) / 2
  var middleY = (fromY + toY) / 2
  var lift = Math.hypot(toX - fromX, toY - fromY) * 0.3
  return { x: middleX, y: middleY - lift }
}
