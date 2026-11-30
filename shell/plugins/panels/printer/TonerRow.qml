import QtQuick
import qs.Commons
import "PrinterModel.js" as PrinterModel

Item {
  id: root

  required property var modelData

  readonly property bool known: modelData.level !== null && modelData.level !== undefined
  readonly property real fraction: known ? Math.max(0, Math.min(100, modelData.level)) / 100 : 0
  readonly property color barColour: PrinterModel.tonerColour(modelData, Qt.darker(Colors.foreground, 1.2))

  implicitHeight: nameText.implicitHeight + Style.space(6)

  Text {
    id: nameText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(84)
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: PrinterModel.tonerLabel(root.modelData)
    color: Qt.darker(Colors.foreground, 1.3)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Rectangle {
    anchors.left: nameText.right
    anchors.right: levelText.left
    anchors.rightMargin: Style.space(14)
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(6)
    radius: height / 2
    color: Util.alpha(Colors.foreground, 0.08)

    Rectangle {
      width: parent.width * root.fraction
      height: parent.height
      radius: parent.radius
      color: root.fraction <= 0.1 ? Colors.urgent : root.barColour
    }
  }

  Text {
    id: levelText
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: root.known ? Style.space(44) : implicitWidth
    horizontalAlignment: Text.AlignRight
    textFormat: Text.PlainText
    text: root.known ? Math.round(root.modelData.level) + "%" : "Unknown"
    color: !root.known ? Qt.darker(Colors.foreground, 1.5) : (root.fraction <= 0.1 ? Colors.urgent : Colors.foreground)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
