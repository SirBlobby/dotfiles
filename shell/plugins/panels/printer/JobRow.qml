import QtQuick
import qs.Commons
import qs.Ui
import "PrinterModel.js" as PrinterModel

Item {
  id: root

  required property var modelData

  signal cancelRequested(int jobId)

  readonly property bool printing: modelData.state === "Printing"

  implicitHeight: Math.max(titleText.implicitHeight, cancelButton.implicitHeight) + Style.space(6)

  Text {
    id: stateIcon
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: root.printing ? "" : ""
    color: root.printing ? Colors.blue : Qt.darker(Colors.foreground, 1.5)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Text {
    id: titleText
    anchors.left: stateIcon.right
    anchors.leftMargin: Style.space(10)
    anchors.right: stateText.left
    anchors.rightMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: root.modelData.title
    color: Qt.darker(Colors.foreground, 1.2)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Text {
    id: stateText
    anchors.right: cancelButton.left
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: PrinterModel.jobText(root.modelData)
    color: root.printing ? Colors.foreground : Qt.darker(Colors.foreground, 1.5)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  CardIconButton {
    id: cancelButton
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    icon: ""
    onActivated: root.cancelRequested(root.modelData.id)
  }
}
