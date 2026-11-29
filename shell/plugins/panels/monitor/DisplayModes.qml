import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "DisplayModesModel.js" as DisplayModesModel

Column {
  id: root

  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  property var monitors: []
  property string selectedName: ""

  readonly property color dimmed: Qt.darker(foreground, 1.4)
  readonly property string currentLayout: DisplayModesModel.layoutMode(monitors)
  readonly property var sharedOptions: DisplayModesModel.sharedModeOptions()
  readonly property var singleOptions: DisplayModesModel.singleModeOptions(monitors)
  readonly property var selectedMonitor: DisplayModesModel.findMonitor(monitors, selectedName)
  readonly property string selectedResolution: DisplayModesModel.resolutionOf(selectedMonitor)
  readonly property var resolutionOptions: DisplayModesModel.resolutions(selectedMonitor)
  readonly property var rateOptions: DisplayModesModel.refreshRates(selectedMonitor, selectedResolution)
  readonly property bool hasSeveralMonitors: monitors.length > 1
  readonly property string selectedLabel: hasSeveralMonitors ? selectedName : ""

  signal arrangeRequested()

  function refresh() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function run(commandArguments) {
    actionProcess.command = ["blob-display-mode"].concat(commandArguments)
    if (!actionProcess.running) actionProcess.running = true
  }

  function cellWidth(columns) {
    return (root.width - Style.spacing.xs * (columns - 1)) / columns
  }

  component SectionTitle: Item {
    id: sectionTitle

    property string text: ""
    property string detail: ""

    width: root.width
    implicitHeight: Math.max(titleLabel.implicitHeight, detailLabel.implicitHeight)

    PanelSectionHeader {
      id: titleLabel
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: sectionTitle.text
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Text {
      id: detailLabel
      anchors.right: parent.right
      anchors.rightMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      visible: text !== ""
      textFormat: Text.PlainText
      text: sectionTitle.detail
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
    }
  }

  component OptionPill: Button {
    fontSize: Style.font.caption
    foreground: root.foreground
    fontFamily: root.fontFamily
    horizontalPadding: Style.spacing.sm
    verticalPadding: Style.spacing.controlPaddingY
    bordered: true
  }

  component ModeTile: Button {
    fontSize: Style.font.bodySmall
    iconSize: Style.font.title
    foreground: root.foreground
    fontFamily: root.fontFamily
    horizontalPadding: Style.spacing.sm
    verticalPadding: Style.space(10)
    bordered: true
  }

  spacing: Style.space(10)

  Process {
    id: statusProcess
    command: ["blob-display-mode", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.monitors = DisplayModesModel.parseStatus(text)
        root.selectedName = DisplayModesModel.defaultSelection(root.monitors, root.selectedName)
      }
    }
  }

  Process {
    id: actionProcess
    onRunningChanged: if (!running) settleTimer.restart()
  }

  Timer {
    id: settleTimer
    interval: 400
    onTriggered: root.refresh()
  }

  SectionTitle {
    visible: root.hasSeveralMonitors
    text: "DISPLAY MODE"
  }

  Grid {
    visible: root.hasSeveralMonitors
    width: parent.width
    columns: 2
    spacing: Style.spacing.xs

    Repeater {
      model: root.sharedOptions

      ModeTile {
        required property var modelData
        width: root.cellWidth(2)
        iconText: modelData.glyph
        text: modelData.label
        active: root.currentLayout === modelData.id
        onClicked: root.run(modelData.command)
      }
    }
  }

  Grid {
    visible: root.hasSeveralMonitors
    width: parent.width
    columns: Math.max(1, Math.min(3, root.singleOptions.length))
    spacing: Style.spacing.xs

    Repeater {
      model: root.singleOptions

      ModeTile {
        required property var modelData
        width: root.cellWidth(Math.max(1, Math.min(3, root.singleOptions.length)))
        iconText: modelData.glyph
        text: modelData.label
        active: root.currentLayout === modelData.id
        onClicked: root.run(modelData.command)
      }
    }
  }

  PanelSeparator {
    visible: root.hasSeveralMonitors
    foreground: root.foreground
  }

  SectionTitle {
    text: "DISPLAYS"
  }

  Repeater {
    model: root.monitors

    CursorSurface {
      id: monitorRow

      required property var modelData

      readonly property bool isSelected: root.selectedName === modelData.name

      width: root.width
      implicitHeight: monitorContent.implicitHeight + Style.space(18)
      current: isSelected
      foreground: root.foreground
      fill: Style.hoverFillFor(root.foreground, Colors.accent)
      currentFill: Style.selectedFillFor(root.foreground, Colors.accent)

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.selectedName = monitorRow.modelData.name
      }

      Item {
        id: monitorContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.space(10)
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: Math.max(monitorBadge.height, monitorText.implicitHeight)

        Rectangle {
          id: monitorBadge
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(36)
          height: width
          radius: Style.cornerRadius > 0 ? width / 2 : 0
          color: monitorRow.modelData.enabled
            ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)
            : "transparent"
          border.width: monitorRow.modelData.enabled ? 0 : 1
          border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.2)

          Text {
            anchors.centerIn: parent
            text: DisplayModesModel.monitorGlyph(monitorRow.modelData.name)
            color: monitorRow.modelData.enabled ? root.foreground : root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
          }
        }

        Column {
          id: monitorText
          anchors.left: monitorBadge.right
          anchors.leftMargin: Style.space(12)
          anchors.right: primaryControl.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(2)

          Row {
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              text: monitorRow.modelData.name
              color: monitorRow.modelData.enabled ? root.foreground : root.dimmed
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              font.bold: true
            }

            Text {
              visible: monitorRow.modelData.primary && root.hasSeveralMonitors
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "PRIMARY"
              color: Colors.accent
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1
            }
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            textFormat: Text.PlainText
            text: monitorRow.modelData.description
            color: root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: DisplayModesModel.summary(monitorRow.modelData)
            color: monitorRow.modelData.enabled ? root.foreground : root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        Text {
          id: primaryControl
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: root.hasSeveralMonitors && monitorRow.modelData.enabled
          text: monitorRow.modelData.primary ? "󰓎" : "󰓒"
          color: monitorRow.modelData.primary
            ? Colors.accent
            : (primaryMouse.containsMouse ? root.foreground : root.dimmed)
          font.family: root.fontFamily
          font.pixelSize: Style.font.title

          MouseArea {
            id: primaryMouse
            anchors.fill: parent
            anchors.margins: -Style.space(6)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (!monitorRow.modelData.primary) root.run(["primary", monitorRow.modelData.name])

            PanelToolTip {
              visible: primaryMouse.containsMouse
              text: monitorRow.modelData.primary ? "Primary display" : "Make primary"
              fontFamily: root.fontFamily
            }
          }
        }
      }
    }
  }

  PanelSeparator {
    visible: root.resolutionOptions.length > 0
    foreground: root.foreground
  }

  SectionTitle {
    visible: root.resolutionOptions.length > 0
    text: "RESOLUTION"
    detail: root.selectedLabel
  }

  Grid {
    visible: root.resolutionOptions.length > 0
    width: parent.width
    columns: 4
    spacing: Style.spacing.xs

    Repeater {
      model: root.resolutionOptions

      OptionPill {
        required property string modelData
        width: root.cellWidth(4)
        text: modelData
        active: root.selectedResolution === modelData
        onClicked: {
          var mode = DisplayModesModel.bestModeFor(root.selectedMonitor, modelData)
          if (mode !== "") root.run(["resolution", root.selectedName, mode])
        }
      }
    }
  }

  SectionTitle {
    visible: root.rateOptions.length > 0
    text: "REFRESH RATE"
    detail: root.selectedLabel
  }

  Grid {
    visible: root.rateOptions.length > 0
    width: parent.width
    columns: 4
    spacing: Style.spacing.xs

    Repeater {
      model: root.rateOptions

      OptionPill {
        required property var modelData
        width: root.cellWidth(4)
        text: modelData.label
        active: DisplayModesModel.isCurrentRate(root.selectedMonitor, modelData.rate)
        onClicked: root.run(["resolution", root.selectedName, modelData.mode])
      }
    }
  }

  PanelSeparator {
    visible: root.hasSeveralMonitors
    foreground: root.foreground
  }

  ModeTile {
    visible: root.hasSeveralMonitors
    width: parent.width
    iconText: "󰍺"
    text: "Arrange displays"
    onClicked: root.arrangeRequested()
  }
}
