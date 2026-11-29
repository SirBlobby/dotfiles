import QtQuick
import qs.Commons
import qs.Ui
import "../world-clock/Model.js" as ClockModel
import "WeatherModel.js" as WeatherModel

Card {
  id: root

  property var shellConfig: null
  property bool opened: false
  property int maximumCities: 5

  readonly property var shownCities: store.cityViews.slice(0, maximumCities)
  readonly property int hiddenCount: Math.max(0, store.cityViews.length - maximumCities)

  signal openRequested(string cityId)

  function cityIdAt(position) {
    for (var i = 0; i < cityRepeater.count; i++) {
      var line = cityRepeater.itemAt(i)
      if (!line) continue
      var local = line.mapFromItem(cardTap.parent, position.x, position.y)
      if (local.y >= 0 && local.y <= line.height) return line.modelData.id
    }
    return ""
  }

  implicitWidth: Style.spaceReal(300)
  border.color: cardHover.hovered ? Colors.accent : borderColor

  onOpenedChanged: if (opened) store.refresh(false)

  WeatherStore {
    id: store
    legacySettings: ClockModel.legacyEntry(root.shellConfig)
  }

  HoverHandler {
    id: cardHover
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    id: cardTap
    onTapped: function(eventPoint) { root.openRequested(root.cityIdAt(eventPoint.position)) }
  }

  CardHeader {
    icon: "󰖙"
    title: "Weather"
  }

  Repeater {
    id: cityRepeater
    model: root.shownCities

    Item {
      id: cityLine

      required property var modelData

      readonly property var forecast: store.forecastFor(modelData.id)

      width: parent.width
      height: Math.max(cityName.implicitHeight, cityTemperature.implicitHeight)

      Text {
        id: cityIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Style.spaceReal(20)
        textFormat: Text.PlainText
        text: cityLine.forecast ? WeatherModel.conditionIcon(cityLine.forecast.code, cityLine.forecast.isDay) : ""
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        id: cityName
        anchors.left: cityIcon.right
        anchors.leftMargin: Style.spaceReal(6)
        anchors.right: cityTemperature.left
        anchors.rightMargin: Style.spaceReal(8)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: cityLine.modelData.name
        color: Util.alpha(Colors.foreground, cityLine.modelData.home ? 1 : 0.85)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: cityLine.modelData.home
      }

      Text {
        id: cityTemperature
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: cityLine.forecast
          ? WeatherModel.temperature(cityLine.forecast.temperature, store.useFahrenheit)
            + "  " + WeatherModel.temperature(cityLine.forecast.high, store.useFahrenheit)
            + "/" + WeatherModel.temperature(cityLine.forecast.low, store.useFahrenheit)
          : "--"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  Text {
    visible: store.cityViews.length === 0 || root.hiddenCount > 0
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: store.cityViews.length === 0 ? "No cities yet" : "+" + root.hiddenCount + " more"
    color: Util.alpha(Colors.foreground, 0.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
