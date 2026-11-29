import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

Column {
  id: root

  property var record: null
  property int revision: 0
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.55)
  readonly property var tiles: { var changed = revision; return Model.statTiles(record) }
  readonly property var chart: { var changed = revision; return Model.weekChart(record) }
  readonly property var models: { var changed = revision; return Model.modelBreakdown(record) }
  readonly property int tileColumns: 4
  readonly property real tileWidth: (width - tileGrid.spacing * (tileColumns - 1)) / tileColumns

  spacing: Style.space(14)

  Grid {
    id: tileGrid
    width: parent.width
    columns: root.tileColumns
    spacing: Style.space(6)

    Repeater {
      model: root.tiles

      Rectangle {
        required property var modelData

        width: root.tileWidth
        height: tileColumn.implicitHeight + Style.space(16)
        radius: Style.cornerRadius
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.05)

        Column {
          id: tileColumn
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: Style.space(10)
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: modelData.value
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: modelData.label + (modelData.unit !== "" ? " · " + modelData.unit : "")
            color: root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }

  PanelSectionHeader {
    visible: root.chart.length > 0
    text: "LAST 7 DAYS"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Row {
    id: chartRow
    visible: root.chart.length > 0
    width: parent.width
    height: Style.space(110)
    spacing: Style.space(8)

    Repeater {
      model: root.chart

      Item {
        id: dayColumn

        required property var modelData

        width: (chartRow.width - chartRow.spacing * (root.chart.length - 1)) / Math.max(1, root.chart.length)
        height: chartRow.height

        Text {
          id: dayValue
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: dayBar.top
          anchors.bottomMargin: Style.space(4)
          visible: dayColumn.modelData.tokens > 0
          textFormat: Text.PlainText
          text: Model.formatTokenCount(dayColumn.modelData.tokens)
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }

        Rectangle {
          id: dayBar
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: dayLabel.top
          anchors.bottomMargin: Style.space(6)
          width: parent.width * 0.6
          height: Math.max(Style.space(3), (chartRow.height - dayLabel.height - dayValue.height - Style.space(14)) * dayColumn.modelData.fraction)
          radius: Math.min(Style.cornerRadius, width / 4)
          color: dayColumn.modelData.isToday
            ? Colors.accent
            : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, dayColumn.modelData.tokens > 0 ? 0.45 : 0.12)

          Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }

        Text {
          id: dayLabel
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          textFormat: Text.PlainText
          text: dayColumn.modelData.label
          color: dayColumn.modelData.isToday ? root.foreground : root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: dayColumn.modelData.isToday
        }
      }
    }
  }

  PanelSectionHeader {
    visible: root.models.length > 0
    text: "MODELS"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Repeater {
    model: root.models

    Item {
      id: modelRow

      required property var modelData

      width: root.width
      height: modelName.implicitHeight + Style.space(10)

      Text {
        id: modelName
        anchors.left: parent.left
        anchors.top: parent.top
        width: parent.width * 0.32
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: modelRow.modelData.name
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }

      Rectangle {
        id: shareTrack
        anchors.left: modelName.right
        anchors.right: modelValue.left
        anchors.rightMargin: Style.space(12)
        anchors.verticalCenter: modelName.verticalCenter
        height: Style.space(5)
        radius: height / 2
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.1)

        Rectangle {
          width: parent.width * Model.clamp(modelRow.modelData.share, 0, 1)
          height: parent.height
          radius: parent.radius
          color: root.foreground
        }
      }

      Text {
        id: modelValue
        anchors.right: parent.right
        anchors.verticalCenter: modelName.verticalCenter
        textFormat: Text.PlainText
        text: Model.formatTokenCount(modelRow.modelData.tokens) + "  ·  " + Math.round(modelRow.modelData.share * 100) + "%"
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
