import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

Column {
  id: root

  property var clockStore: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property int shiftMinutes: clockStore ? clockStore.shiftMinutes : 0
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property int stepMinutes: 15
  readonly property int rangeMinutes: 720

  spacing: Style.space(6)

  Item {
    width: parent.width
    height: Math.max(titleText.implicitHeight, resetButton.implicitHeight)

    Text {
      id: titleText
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.shiftMinutes === 0
        ? "TIME SHIFT"
        : "TIME SHIFT  " + Model.formatShift(root.shiftMinutes)
      color: root.shiftMinutes === 0 ? root.dimmed : Colors.accent
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: root.shiftMinutes !== 0
      font.letterSpacing: 1
    }

    Button {
      id: resetButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.shiftMinutes !== 0
      text: "Back to now"
      fontSize: Style.font.caption
      bordered: true
      foreground: root.foreground
      fontFamily: root.fontFamily
      onClicked: root.clockStore.resetShift()
    }
  }

  PanelSlider {
    width: parent.width
    minimum: -root.rangeMinutes
    maximum: root.rangeMinutes
    step: root.stepMinutes
    integer: true
    value: root.shiftMinutes
    trackColor: Util.alpha(root.foreground, 0.15)
    fillColor: root.shiftMinutes === 0 ? root.foreground : Colors.accent
    knobColor: root.shiftMinutes === 0 ? root.foreground : Colors.accent
    onMoved: function(value) { root.clockStore.shiftMinutes = Math.round(value / root.stepMinutes) * root.stepMinutes }
    onReleased: function(value) { root.clockStore.shiftMinutes = Math.round(value / root.stepMinutes) * root.stepMinutes }
  }

  Item {
    width: parent.width
    height: minusLabel.implicitHeight

    Text {
      id: minusLabel
      anchors.left: parent.left
      textFormat: Text.PlainText
      text: "−12h"
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: "now"
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: "+12h"
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
