import QtQuick
import qs.Commons
import qs.Ui
import "PrinterModel.js" as PrinterModel

Column {
  id: root

  property var store: null
  property string tab: "printer"

  signal closeRequested()

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  readonly property bool needsScanner: tab === "scan" && store.loaded && status.scan.available && !status.scan.searched

  onNeedsScannerChanged: if (needsScanner) store.findScanner()

  spacing: Style.space(16)

  Item {
    width: parent.width
    height: tabRow.height

    Row {
      id: tabRow
      anchors.left: parent.left
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(8)
      spacing: Style.space(8)

      Button {
        width: (parent.width - parent.spacing) / 2
        iconText: ""
        text: "Printer"
        selected: root.tab === "printer"
        bordered: true
        onClicked: root.tab = "printer"
      }

      Button {
        width: (parent.width - parent.spacing) / 2
        iconText: "󰚫"
        text: "Scan"
        selected: root.tab === "scan"
        bordered: true
        onClicked: root.tab = "scan"
      }
    }

    CardIconButton {
      id: closeButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      icon: ""
      onActivated: root.closeRequested()
    }
  }

  Item {
    width: parent.width
    height: nameColumn.implicitHeight

    Column {
      id: nameColumn
      anchors.left: parent.left
      anchors.right: mediaText.left
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(4)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: PrinterModel.displayName(root.status)
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.tab === "scan"
          ? (root.store.searchingScanner ? "Looking for the scanner..." : PrinterModel.scannerText(root.status.scan))
          : (root.store.loaded ? PrinterModel.stateText(root.status) : "Checking...")
        color: (root.tab === "scan" ? root.status.scan.error !== "" : (root.store.loaded && PrinterModel.hasProblem(root.status)))
          ? Colors.urgent
          : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }

    Text {
      id: mediaText
      visible: root.tab === "printer" && root.status.media !== ""
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "  " + root.status.media
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }

  Text {
    visible: root.store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  PanelSeparator {
    width: parent.width
  }

  PrinterTab {
    visible: root.tab === "printer"
    width: parent.width
    store: root.store
  }

  ScanTab {
    visible: root.tab === "scan"
    width: parent.width
    store: root.store
  }
}
