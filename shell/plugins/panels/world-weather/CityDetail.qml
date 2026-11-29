import QtQuick
import qs.Commons
import qs.Ui
import "DetailModel.js" as DetailModel
import "WeatherModel.js" as WeatherModel

Column {
  id: root

  property var detail: null
  property var forecast: null
  property bool failed: false
  property bool useFahrenheit: false
  property bool use24Hour: true
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var current: detail ? detail.current : forecast
  readonly property var today: detail && detail.days.length > 0 ? detail.days[0] : forecast
  readonly property var stats: detail ? [
    { label: "WIND", value: DetailModel.windWithDirection(current.wind, current.windDirection, useFahrenheit) },
    { label: "GUSTS", value: WeatherModel.wind(current.gusts, useFahrenheit) },
    { label: "HUMIDITY", value: WeatherModel.percent(current.humidity) },
    { label: "DEW POINT", value: WeatherModel.temperature(current.dewPoint, useFahrenheit) },
    { label: "PRESSURE", value: DetailModel.pressure(current.pressure, useFahrenheit) },
    { label: "VISIBILITY", value: DetailModel.visibility(current.visibility, useFahrenheit) },
    { label: "CLOUD COVER", value: WeatherModel.percent(current.cloudCover) },
    { label: "UV INDEX", value: DetailModel.uvLabel(current.uvIndex) },
    { label: "RAIN NOW", value: WeatherModel.precipitation(current.precipitation, useFahrenheit) },
    { label: "RAIN CHANCE", value: WeatherModel.percent(today.rainChance) },
    { label: "SUNRISE", value: WeatherModel.clockTime(today.sunrise, use24Hour) },
    { label: "SUNSET", value: WeatherModel.clockTime(today.sunset, use24Hour) }
  ] : []
  readonly property string statusText: {
    if (detail) return ""
    if (failed) return "Could not load the detailed forecast. Press r to try again."
    return "Loading hourly and 7-day forecast..."
  }

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.letterSpacing: 1
    font.bold: true
  }

  spacing: Style.space(18)

  Item {
    width: parent.width
    height: Math.max(heroRow.implicitHeight, rangeColumn.implicitHeight)

    Row {
      id: heroRow
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(20)

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.current ? WeatherModel.conditionIcon(root.current.code, root.current.isDay) : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: 72
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)

        Text {
          textFormat: Text.PlainText
          text: root.current ? WeatherModel.temperature(root.current.temperature, root.useFahrenheit) : "--"
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: 60
          font.bold: true
        }

        Text {
          textFormat: Text.PlainText
          text: root.current ? WeatherModel.conditionLabel(root.current.code) : ""
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }
      }
    }

    Column {
      id: rangeColumn
      visible: root.current !== null && root.today !== null
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(6)

      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: root.today
          ? "H " + WeatherModel.temperature(root.today.high, root.useFahrenheit) + "   L " + WeatherModel.temperature(root.today.low, root.useFahrenheit)
          : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.heading
      }

      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: root.current ? "Feels like " + WeatherModel.temperature(root.current.feelsLike, root.useFahrenheit) : ""
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  Text {
    visible: root.statusText !== ""
    textFormat: Text.PlainText
    text: root.statusText
    color: root.failed ? Colors.urgent : root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.body
    font.italic: true
  }

  Grid {
    id: statGrid
    visible: root.stats.length > 0
    width: parent.width
    columns: 6
    rowSpacing: Style.space(14)
    columnSpacing: Style.space(8)

    Repeater {
      model: root.stats

      Column {
        required property var modelData

        width: (statGrid.width - statGrid.columnSpacing * (statGrid.columns - 1)) / statGrid.columns
        spacing: Style.space(3)

        SectionLabel {
          text: modelData.label
          font.bold: false
        }

        Text {
          textFormat: Text.PlainText
          text: modelData.value
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }
      }
    }
  }

  PanelSeparator {
    visible: root.detail !== null
    foreground: root.foreground
  }

  SectionLabel {
    visible: root.detail !== null
    text: "NEXT 24 HOURS"
  }

  HourlyStrip {
    visible: root.detail !== null
    width: parent.width
    hours: root.detail ? root.detail.hours : []
    useFahrenheit: root.useFahrenheit
    use24Hour: root.use24Hour
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  PanelSeparator {
    visible: root.detail !== null
    foreground: root.foreground
  }

  SectionLabel {
    visible: root.detail !== null
    text: "7 DAYS"
  }

  DailyList {
    visible: root.detail !== null
    width: parent.width
    days: root.detail ? root.detail.days : []
    currentTemperature: root.current ? root.current.temperature : null
    useFahrenheit: root.useFahrenheit
    foreground: root.foreground
    fontFamily: root.fontFamily
  }
}
