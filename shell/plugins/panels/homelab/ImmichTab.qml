import QtQuick
import qs.Commons
import qs.Ui
import "HomelabFormat.js" as HomelabFormat

Column {
  id: root

  property var status: ({})

  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  component Stat: Column {
    property string value: ""
    property string label: ""

    width: (parent.width - parent.spacing * 2) / 3

    Text {
      textFormat: Text.PlainText
      text: parent.value
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.display
      font.bold: true
    }

    Text {
      textFormat: Text.PlainText
      text: parent.label
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  spacing: Style.space(12)

  Row {
    width: parent.width
    spacing: Style.space(10)

    Stat { value: HomelabFormat.count(root.status.photos); label: "photos" }
    Stat { value: HomelabFormat.count(root.status.videos); label: "videos" }
    Stat {
      value: root.status.usageBytes !== null && root.status.usageBytes !== undefined ? HomelabFormat.bytes(root.status.usageBytes) : String(root.status.users || 1)
      label: root.status.usageBytes !== null && root.status.usageBytes !== undefined ? "library size" : "user"
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(5)

    Item {
      width: parent.width
      height: diskLabel.implicitHeight

      SectionLabel {
        id: diskLabel
        text: "SERVER DISK"
      }

      SectionLabel {
        anchors.right: parent.right
        text: HomelabFormat.bytes(root.status.diskUsedBytes) + " OF " + HomelabFormat.bytes(root.status.diskSizeBytes)
      }
    }

    Rectangle {
      width: parent.width
      height: Style.space(6)
      color: Util.alpha(Colors.foreground, 0.08)

      Rectangle {
        width: parent.width * Math.min(1, (root.status.diskPercent || 0) / 100)
        height: parent.height
        color: (root.status.diskPercent || 0) > 90 ? Colors.urgent : Colors.blue
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel { text: "JOBS" }

  Text {
    visible: root.status.admin !== true
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Use an admin API key to see server totals and background jobs."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    visible: root.status.admin === true && (root.status.jobs || []).length === 0
    textFormat: Text.PlainText
    text: "All jobs are idle"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.status.jobs || []

    Item {
      id: jobRow

      required property var modelData

      width: parent.width
      height: jobName.implicitHeight + Style.space(4)

      Text {
        id: jobName
        anchors.left: parent.left
        textFormat: Text.PlainText
        text: HomelabFormat.jobName(jobRow.modelData.name) + (jobRow.modelData.paused ? "  ·  paused" : "")
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: [jobRow.modelData.active ? jobRow.modelData.active + " running" : "",
               jobRow.modelData.waiting ? HomelabFormat.count(jobRow.modelData.waiting) + " waiting" : "",
               jobRow.modelData.failed ? jobRow.modelData.failed + " failed" : ""].filter(function(part) { return part }).join("  ·  ")
        color: jobRow.modelData.failed ? Colors.urgent : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}
