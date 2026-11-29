import QtQuick
import qs.Commons
import "DetailModel.js" as DetailModel
import "WeatherModel.js" as WeatherModel

Column {
  id: root

  property var days: []
  property var currentTemperature: null
  property bool useFahrenheit: false
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var range: DetailModel.valueRange(days, "low", "high")
  readonly property real dayWidth: Style.space(64)
  readonly property real conditionWidth: Style.space(150)
  readonly property real rainWidth: Style.space(70)
  readonly property real temperatureWidth: Style.space(44)
  readonly property real extraWidth: Style.space(190)

  function fraction(value) {
    return Math.max(0, Math.min(1, (value - range.low) / (range.high - range.low)))
  }

  spacing: Style.space(2)

  Repeater {
    model: root.days

    Rectangle {
      id: dayRow

      required property var modelData
      required property int index

      readonly property bool hasRange: typeof modelData.low === "number" && typeof modelData.high === "number"
      readonly property bool showsCurrent: index === 0 && typeof root.currentTemperature === "number"

      width: root.width
      height: Style.space(36)
      radius: Style.cornerRadius
      color: index === 0 ? Util.alpha(root.foreground, 0.06) : "transparent"

      Row {
        id: leadingCells
        anchors.left: parent.left
        anchors.leftMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          width: root.dayWidth
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: DetailModel.dayLabel(dayRow.modelData.date, dayRow.index)
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          font.bold: dayRow.index === 0
        }

        Text {
          width: Style.space(30)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: WeatherModel.conditionIcon(dayRow.modelData.code, true)
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.heading
        }

        Text {
          width: root.conditionWidth
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: WeatherModel.conditionLabel(dayRow.modelData.code)
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          width: root.rainWidth
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "󰖗 " + WeatherModel.percent(dayRow.modelData.rainChance)
          color: (dayRow.modelData.rainChance || 0) >= 30 ? Colors.accent : root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          width: root.temperatureWidth
          anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: Text.AlignRight
          textFormat: Text.PlainText
          text: WeatherModel.temperature(dayRow.modelData.low, root.useFahrenheit)
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }
      }

      Rectangle {
        id: rangeTrack
        anchors.left: leadingCells.right
        anchors.leftMargin: Style.space(12)
        anchors.right: highText.left
        anchors.rightMargin: Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        height: Style.space(6)
        radius: height / 2
        color: Util.alpha(root.foreground, 0.08)

        Rectangle {
          visible: dayRow.hasRange
          x: root.fraction(dayRow.modelData.low) * rangeTrack.width
          width: Math.max(parent.height, (root.fraction(dayRow.modelData.high) - root.fraction(dayRow.modelData.low)) * rangeTrack.width)
          height: parent.height
          radius: parent.radius
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Util.alpha(Colors.accent, 0.55) }
            GradientStop { position: 1; color: Colors.accent }
          }
        }

        Rectangle {
          visible: dayRow.showsCurrent
          x: root.fraction(root.currentTemperature || 0) * rangeTrack.width - width / 2
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(10)
          height: width
          radius: width / 2
          color: root.foreground
          border.width: 2
          border.color: Colors.background
        }
      }

      Text {
        id: highText
        anchors.right: extraText.left
        anchors.verticalCenter: parent.verticalCenter
        width: root.temperatureWidth
        textFormat: Text.PlainText
        text: WeatherModel.temperature(dayRow.modelData.high, root.useFahrenheit)
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Text {
        id: extraText
        anchors.right: parent.right
        anchors.rightMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        width: root.extraWidth
        horizontalAlignment: Text.AlignRight
        textFormat: Text.PlainText
        text: "UV " + (typeof dayRow.modelData.uvMax === "number" ? Math.round(dayRow.modelData.uvMax) : "--")
          + "   " + WeatherModel.wind(dayRow.modelData.windMax, root.useFahrenheit)
          + "   " + WeatherModel.precipitation(dayRow.modelData.rainTotal, root.useFahrenheit)
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
