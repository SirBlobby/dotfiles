import QtQuick
import qs.Commons
import qs.Ui
import "PrinterModel.js" as PrinterModel

Column {
  id: root

  property var store: null

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  spacing: Style.space(12)

  Column {
    visible: root.status.toners.length > 0
    width: parent.width
    spacing: Style.space(4)

    SectionLabel { text: "TONER" }

    Repeater {
      model: root.status.toners

      TonerRow {
        width: parent.width
      }
    }

    Text {
      visible: PrinterModel.levelsUnknown(root.status)
      width: parent.width
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      text: "The printer cannot read these cartridges' levels, which is normal for third-party toner."
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  PanelSeparator {
    visible: root.status.toners.length > 0
    width: parent.width
  }

  Column {
    width: parent.width
    spacing: Style.space(4)

    Item {
      width: parent.width
      height: queueLabel.implicitHeight

      SectionLabel {
        id: queueLabel
        anchors.left: parent.left
        text: "QUEUE"
      }

      SectionLabel {
        anchors.right: parent.right
        text: String(root.status.jobs.length)
      }
    }

    Text {
      visible: root.status.jobs.length === 0
      textFormat: Text.PlainText
      text: "Nothing waiting to print"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Repeater {
      model: root.status.jobs

      JobRow {
        width: parent.width
        onCancelRequested: function(jobId) { root.store.send(["cancel", String(jobId)]) }
      }
    }

    Button {
      visible: root.status.jobs.length > 0
      width: parent.width
      text: "Cancel all my jobs"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send(["cancel-all"])
    }
  }

  PanelSeparator {
    width: parent.width
  }

  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.space(8)
    rowSpacing: Style.space(8)

    readonly property real cellWidth: (width - columnSpacing) / 2

    Button {
      width: parent.cellWidth
      iconText: root.status.paused ? "" : ""
      text: root.status.paused ? "Resume" : "Pause"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send([root.status.paused ? "resume" : "pause"])
    }

    Button {
      width: parent.cellWidth
      iconText: ""
      text: "Test page"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send(["test-page"])
    }

    Button {
      width: parent.cellWidth
      iconText: ""
      text: "Web page"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.send(["web"])
    }

    Button {
      width: parent.cellWidth
      iconText: ""
      text: "Settings"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.open("settings")
    }
  }
}
