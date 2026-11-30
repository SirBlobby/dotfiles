import QtQuick
import qs.Commons
import qs.Ui
import "PrinterModel.js" as PrinterModel

Column {
  id: root

  property var store: null

  readonly property var scan: store.status.scan
  readonly property var settings: scan.settings
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool ready: scan.available && !scan.scanning

  spacing: Style.space(12)

  Column {
    visible: root.scan.available
    width: parent.width
    spacing: Style.space(10)

    OptionRow {
      width: parent.width
      title: "Source"
      options: PrinterModel.sourceOptions(root.scan)
      value: root.settings.source
      onPicked: function(value) { root.store.setScanOption("source", value) }
    }

    OptionRow {
      width: parent.width
      title: "Colour"
      options: PrinterModel.COLOUR_OPTIONS
      value: root.settings.colour
      onPicked: function(value) { root.store.setScanOption("colour", value) }
    }

    OptionRow {
      width: parent.width
      title: "Quality (dpi)"
      options: PrinterModel.dpiOptions(root.scan)
      value: root.settings.dpi
      onPicked: function(value) { root.store.setScanOption("dpi", value) }
    }

    OptionRow {
      width: parent.width
      title: "Page size"
      options: PrinterModel.SIZE_OPTIONS
      value: root.settings.size
      onPicked: function(value) { root.store.setScanOption("size", value) }
    }

    OptionRow {
      width: parent.width
      title: "Format"
      options: PrinterModel.FORMAT_OPTIONS
      value: root.settings.format
      onPicked: function(value) { root.store.setScanOption("format", value) }
    }

    Item {
      width: parent.width
      height: Math.max(openText.implicitHeight, openSwitch.implicitHeight)

      Text {
        id: openText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "Open the file after scanning"
        color: Qt.darker(Colors.foreground, 1.3)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      ToggleSwitch {
        id: openSwitch
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        checked: root.settings.open === "on"
        onToggled: root.store.setScanOption("open", root.settings.open === "on" ? "off" : "on")
      }
    }
  }

  Text {
    visible: root.scan.available && root.scan.device === "" && root.scan.searched
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "No scanner found yet. Make sure the printer is on and on the same network."
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Button {
    visible: root.scan.available
    width: parent.width
    iconText: root.scan.scanning ? "" : "󰚫"
    text: root.scan.scanning ? "Cancel scan" : (root.store.searchingScanner ? "Looking for the scanner..." : "Scan")
    bordered: true
    verticalPadding: Style.space(12)
    onClicked: {
      if (root.scan.scanning) root.store.send(["scan-cancel"])
      else if (!root.store.searchingScanner) root.store.startScan()
    }
  }

  Column {
    visible: root.scan.lastFile !== ""
    width: parent.width
    spacing: Style.space(8)

    PanelSeparator {
      width: parent.width
    }

    Text {
      textFormat: Text.PlainText
      text: "LAST SCAN"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }

    Text {
      width: parent.width
      elide: Text.ElideMiddle
      textFormat: Text.PlainText
      text: (root.scan.lastName.toLowerCase().endsWith(".pdf") ? "" : "") + "  " + root.scan.lastName
      color: Qt.darker(Colors.foreground, 1.2)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Row {
      width: parent.width
      spacing: Style.space(8)

      Button {
        width: (parent.width - parent.spacing) / 2
        iconText: ""
        text: "Open"
        fontSize: Style.font.bodySmall
        bordered: true
        onClicked: root.store.open("open-last")
      }

      Button {
        width: (parent.width - parent.spacing) / 2
        iconText: ""
        text: "Folder"
        fontSize: Style.font.bodySmall
        bordered: true
        onClicked: root.store.open("folder")
      }
    }
  }
}
