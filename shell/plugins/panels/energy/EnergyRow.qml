import QtQuick
import qs.Commons

Item {
  id: root

  required property var modelData
  property real maximum: 1

  readonly property color textColor: modelData.kwh > 0 ? Colors.foreground : Qt.darker(Colors.foreground, 1.8)

  implicitHeight: labelText.implicitHeight + Style.space(8)

  Text {
    id: labelText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(110)
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: root.modelData.label
    color: root.textColor
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    font.bold: root.modelData.current
  }

  Rectangle {
    anchors.left: labelText.right
    anchors.right: kwhText.left
    anchors.rightMargin: Style.space(16)
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(5)
    radius: height / 2
    color: Util.alpha(Colors.foreground, 0.08)

    Rectangle {
      width: parent.width * Math.min(1, root.modelData.kwh / Math.max(root.maximum, 0.001))
      height: parent.height
      radius: parent.radius
      color: root.modelData.current ? Colors.blue : Qt.darker(Colors.foreground, 1.4)
    }
  }

  Text {
    id: kwhText
    anchors.right: costText.left
    anchors.rightMargin: Style.space(16)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(80)
    horizontalAlignment: Text.AlignRight
    textFormat: Text.PlainText
    text: root.modelData.kwh.toFixed(2) + " kWh"
    color: root.textColor
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Text {
    id: costText
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(64)
    horizontalAlignment: Text.AlignRight
    textFormat: Text.PlainText
    text: root.modelData.cost
    color: root.textColor
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
