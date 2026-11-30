import QtQuick
import qs.Commons
import "RazerModel.js" as RazerModel

Flow {
  id: root

  property string value: ""
  property bool showThemeColours: true
  property real swatchSize: Style.space(24)

  signal picked(string colour)

  readonly property var colours: (showThemeColours
    ? [RazerModel.hexColour(Colors.blue), RazerModel.hexColour(Colors.magenta), RazerModel.hexColour(Colors.accent)]
    : []).concat(RazerModel.SWATCHES)

  spacing: Style.space(6)

  Repeater {
    model: root.colours

    Rectangle {
      id: swatch

      required property string modelData

      readonly property bool chosen: RazerModel.sameColour(modelData, root.value)

      width: root.swatchSize
      height: width
      radius: width / 2
      color: "transparent"
      border.width: chosen ? 2 : (swatchMouse.containsMouse ? 1 : 0)
      border.color: Colors.foreground

      Rectangle {
        anchors.centerIn: parent
        width: parent.width - Style.space(6)
        height: width
        radius: width / 2
        color: swatch.modelData
      }

      MouseArea {
        id: swatchMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(swatch.modelData)
      }
    }
  }
}
