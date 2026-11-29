import QtQuick
import qs.Commons
import qs.Ui
import "TrafficModel.js" as TrafficModel

Column {
  id: root

  property var apps: []
  property var totals: ({ upload: 0, download: 0 })
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property int maximumRows: 8

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property real busiest: apps.reduce(function(highest, app) { return Math.max(highest, app.upload + app.download) }, 0)

  spacing: Style.space(6)

  Item {
    width: parent.width
    height: header.implicitHeight

    PanelSectionHeader {
      id: header
      anchors.left: parent.left
      text: "LIVE TRAFFIC"
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: header.verticalCenter
      textFormat: Text.PlainText
      text: "↑ " + TrafficModel.formatRate(root.totals.upload) + "    ↓ " + TrafficModel.formatRate(root.totals.download)
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  Text {
    visible: root.apps.length === 0
    textFormat: Text.PlainText
    text: "No open connections"
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    font.italic: true
  }

  Repeater {
    model: root.apps.slice(0, root.maximumRows)

    Item {
      id: appRow

      required property var modelData

      readonly property real share: root.busiest > 0 ? (modelData.upload + modelData.download) / root.busiest : 0
      readonly property color appColor: Qt.lighter(TrafficModel.appColor(modelData.name), 1.0)

      width: root.width
      height: appName.implicitHeight + Style.space(10)

      Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(Style.space(3), parent.width * 0.55 * appRow.share)
        height: parent.height
        radius: Style.cornerRadius
        color: Util.alpha(appRow.appColor, appRow.share > 0 ? 0.22 : 0.08)

        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
      }

      Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(3)
        height: parent.height * 0.6
        radius: width / 2
        color: appRow.appColor
      }

      Text {
        id: appName
        anchors.left: parent.left
        anchors.leftMargin: Style.space(10)
        anchors.right: appRates.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: appRow.modelData.name + "  ·  " + appRow.modelData.connections
          + (appRow.modelData.connections === 1 ? " connection" : " connections")
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: appRates
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "↑ " + TrafficModel.formatRate(appRow.modelData.upload) + "   ↓ " + TrafficModel.formatRate(appRow.modelData.download)
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
