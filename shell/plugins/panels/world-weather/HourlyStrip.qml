import QtQuick
import qs.Commons
import "DetailModel.js" as DetailModel
import "WeatherModel.js" as WeatherModel

Row {
  id: root

  property var hours: []
  property bool useFahrenheit: false
  property bool use24Hour: true
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var range: DetailModel.valueRange(hours, "temperature", "temperature")
  readonly property real columnWidth: width / Math.max(1, hours.length)
  readonly property real graphHeight: Style.space(36)
  readonly property real barHeight: Style.space(28)

  Repeater {
    model: root.hours

    Rectangle {
      id: hourColumn

      required property var modelData
      required property int index

      readonly property real warmth: typeof modelData.temperature === "number"
        ? (modelData.temperature - root.range.low) / (root.range.high - root.range.low)
        : 0
      readonly property real rainFraction: typeof modelData.rainChance === "number" ? modelData.rainChance / 100 : 0

      width: root.columnWidth
      height: hourContent.implicitHeight + Style.space(12)
      radius: Style.cornerRadius
      color: index === 0 ? Util.alpha(root.foreground, 0.06) : "transparent"

      Column {
        id: hourContent
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: DetailModel.hourLabel(hourColumn.modelData.time, hourColumn.index, root.use24Hour)
          color: hourColumn.index === 0 ? root.foreground : root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: hourColumn.index === 0
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: WeatherModel.conditionIcon(hourColumn.modelData.code, hourColumn.modelData.isDay)
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.heading
        }

        Item {
          anchors.horizontalCenter: parent.horizontalCenter
          width: root.columnWidth
          height: root.graphHeight + temperatureText.implicitHeight

          Text {
            id: temperatureText
            anchors.horizontalCenter: parent.horizontalCenter
            y: (1 - hourColumn.warmth) * root.graphHeight
            textFormat: Text.PlainText
            text: WeatherModel.temperature(hourColumn.modelData.temperature, root.useFahrenheit)
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }
        }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          width: Style.space(6)
          height: root.barHeight
          radius: width / 2
          color: Util.alpha(root.foreground, 0.08)

          Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * hourColumn.rainFraction
            radius: width / 2
            color: Colors.accent
          }
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: WeatherModel.percent(hourColumn.modelData.rainChance)
          color: hourColumn.rainFraction >= 0.3 ? Colors.accent : root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
