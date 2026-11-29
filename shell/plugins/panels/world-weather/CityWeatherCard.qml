import QtQuick
import qs.Commons
import qs.Ui
import "WeatherModel.js" as WeatherModel

Rectangle {
  id: root

  property var city: ({ id: "", name: "", region: "", home: false })
  property var forecast: null
  property bool useFahrenheit: false
  property bool use24Hour: true
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property bool hasForecast: forecast !== null
  readonly property var stats: hasForecast ? [
    { label: "WIND", value: WeatherModel.wind(forecast.wind, useFahrenheit) },
    { label: "HUMIDITY", value: WeatherModel.percent(forecast.humidity) },
    { label: "RAIN", value: WeatherModel.percent(forecast.rainChance) },
    { label: "SUNRISE", value: WeatherModel.clockTime(forecast.sunrise, use24Hour) },
    { label: "SUNSET", value: WeatherModel.clockTime(forecast.sunset, use24Hour) }
  ] : []

  signal selected()

  component CaptionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.letterSpacing: 1
  }

  implicitHeight: content.implicitHeight + Style.space(32)
  radius: Style.cornerRadius
  color: cardHover.hovered
    ? Qt.rgba(foreground.r, foreground.g, foreground.b, 0.08)
    : Qt.rgba(foreground.r, foreground.g, foreground.b, 0.04)
  border.width: 1
  border.color: cardHover.hovered
    ? Colors.accent
    : city.home
      ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.5)
      : Qt.rgba(foreground.r, foreground.g, foreground.b, 0.08)

  HoverHandler {
    id: cardHover
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    onTapped: root.selected()
  }

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(20)
    anchors.rightMargin: Style.space(20)
    spacing: Style.space(14)

    Row {
      width: parent.width
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: root.city.name
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.city.region
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }

      CaptionLabel {
        visible: root.city.home
        anchors.verticalCenter: parent.verticalCenter
        text: "HOME"
        color: Colors.accent
        font.bold: true
      }
    }

    Item {
      width: parent.width
      height: Math.max(heroRow.implicitHeight, rangeColumn.implicitHeight)

      Row {
        id: heroRow
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(16)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.hasForecast ? WeatherModel.conditionIcon(root.forecast.code, root.forecast.isDay) : ""
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: 48
        }

        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Text {
            textFormat: Text.PlainText
            text: root.hasForecast ? WeatherModel.temperature(root.forecast.temperature, root.useFahrenheit) : "--"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: 44
            font.bold: true
          }

          Text {
            textFormat: Text.PlainText
            text: root.hasForecast ? WeatherModel.conditionLabel(root.forecast.code) : "Loading forecast..."
            color: root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
        }
      }

      Column {
        id: rangeColumn
        visible: root.hasForecast
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(4)

        Text {
          anchors.right: parent.right
          textFormat: Text.PlainText
          text: root.hasForecast
            ? "H " + WeatherModel.temperature(root.forecast.high, root.useFahrenheit) + "   L " + WeatherModel.temperature(root.forecast.low, root.useFahrenheit)
            : ""
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }

        Text {
          anchors.right: parent.right
          textFormat: Text.PlainText
          text: root.hasForecast ? "Feels like " + WeatherModel.temperature(root.forecast.feelsLike, root.useFahrenheit) : ""
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }

    Grid {
      id: statGrid
      visible: root.hasForecast
      width: parent.width
      columns: root.stats.length
      spacing: Style.space(6)

      Repeater {
        model: root.stats

        Column {
          required property var modelData

          width: (statGrid.width - statGrid.spacing * (statGrid.columns - 1)) / Math.max(1, statGrid.columns)
          spacing: Style.space(3)

          CaptionLabel {
            text: modelData.label
          }

          Text {
            textFormat: Text.PlainText
            text: modelData.value
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }

    Rectangle {
      visible: root.hasForecast && root.forecast.days.length > 0
      width: parent.width
      height: 1
      color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)
    }

    Row {
      id: forecastRow
      visible: root.hasForecast && root.forecast.days.length > 0
      width: parent.width

      Repeater {
        model: root.hasForecast ? root.forecast.days : []

        Row {
          required property var modelData

          width: forecastRow.width / Math.max(1, root.forecast.days.length)
          spacing: Style.space(8)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: WeatherModel.conditionIcon(modelData.code, true)
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
          }

          Column {
            anchors.verticalCenter: parent.verticalCenter

            CaptionLabel {
              text: WeatherModel.shortDay(modelData.date).toUpperCase()
            }

            Text {
              textFormat: Text.PlainText
              text: WeatherModel.temperature(modelData.high, root.useFahrenheit) + " / " + WeatherModel.temperature(modelData.low, root.useFahrenheit)
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }
      }
    }
  }
}
