import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null

  signal closeRequested()
  signal settingsRequested()

  readonly property var status: store.status
  readonly property var history: store.history
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: fromField.activeFocus || toField.activeFocus
  readonly property real totalWatts: Math.max(status.watts || 0, 0.001)
  readonly property var spanOptions: [
    { value: "day", label: "Day" },
    { value: "week", label: "Week" },
    { value: "month", label: "Month" },
    { value: "year", label: "Year" },
    { value: "custom", label: "Custom" }
  ]

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  component LegendItem: Row {
    property color swatch: Colors.foreground
    property string label: ""

    spacing: Style.space(6)

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(8)
      height: width
      radius: width / 2
      color: parent.swatch
    }

    Text {
      textFormat: Text.PlainText
      text: parent.label
      color: Qt.darker(Colors.foreground, 1.2)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }

  spacing: Style.space(14)

  Item {
    width: parent.width
    height: heroColumn.implicitHeight

    Text {
      id: boltIcon
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: ""
      color: root.status.onBattery ? Colors.magenta : Colors.blue
      font.family: Style.font.family
      font.pixelSize: Style.font.display * 1.3
    }

    Column {
      id: heroColumn
      anchors.left: boltIcon.right
      anchors.leftMargin: Style.space(16)
      anchors.right: settingsButton.left
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: root.status.running ? Math.round(root.status.watts) + " W" : "-- W"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.display * 1.4
        font.bold: true
      }

      SectionLabel {
        text: root.status.running
          ? (root.status.onBattery ? "FROM BATTERY, LAST " : "MEAN, LAST ") + root.status.interval + "S"
          : "ENERGY METER IS NOT RUNNING"
      }

      Text {
        visible: root.status.running === true
        textFormat: Text.PlainText
        text: root.status.measured + "% measured"
        color: Qt.darker(Colors.foreground, 1.2)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        visible: root.status.running === true
        textFormat: Text.PlainText
        text: "Since boot " + (root.status.sinceBootKwh || 0).toFixed(2) + " kWh  ·  " + (root.status.sinceBootCost || "")
        color: Qt.darker(Colors.foreground, 1.2)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }

    CardIconButton {
      id: settingsButton
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(4)
      anchors.top: parent.top
      icon: ""
      onActivated: root.settingsRequested()
    }

    CardIconButton {
      id: closeButton
      anchors.right: parent.right
      anchors.top: parent.top
      icon: ""
      onActivated: root.closeRequested()
    }
  }

  Text {
    visible: root.store.loaded && !root.status.running
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Start the meter with: sudo systemctl enable --now blob-energy"
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Column {
    visible: root.status.running === true
    width: parent.width
    spacing: Style.space(10)

    Row {
      width: parent.width
      height: Style.space(8)

      Rectangle {
        width: parent.width * (root.status.cpu || 0) / root.totalWatts
        height: parent.height
        color: Colors.blue
      }

      Rectangle {
        width: parent.width * (root.status.gpu || 0) / root.totalWatts
        height: parent.height
        color: Colors.magenta
      }

      Rectangle {
        width: parent.width * (root.status.rest || 0) / root.totalWatts
        height: parent.height
        color: Qt.darker(Colors.foreground, 1.8)
      }
    }

    Row {
      spacing: Style.space(18)

      LegendItem { swatch: Colors.blue; label: "CPU " + Math.round(root.status.cpu || 0) + " W" }
      LegendItem { swatch: Colors.magenta; label: "GPU " + Math.round(root.status.gpu || 0) + " W" }
      LegendItem { swatch: Qt.darker(Colors.foreground, 1.8); label: "rest " + Math.round(root.status.rest || 0) + " W" }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel {
    width: parent.width
    elide: Text.ElideRight
    text: root.history.title || ""
  }

  ButtonGroup {
    options: root.spanOptions
    value: root.store.span
    fontSize: Style.font.bodySmall
    onChanged: function(value) { root.store.setSpan(value) }
  }

  Row {
    visible: root.store.span === "custom"
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: fromField
      width: (parent.width - showButton.width - parent.spacing * 2) / 2
      placeholderText: "From 2026-11-01"
      text: root.store.customFrom
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: showButton.clicked()
    }

    TextField {
      id: toField
      width: fromField.width
      placeholderText: "To 2026-11-29"
      text: root.store.customTo
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: showButton.clicked()
    }

    Button {
      id: showButton
      text: "Show"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: {
        root.store.customFrom = fromField.text.trim()
        root.store.customTo = toField.text.trim()
        root.store.loadHistory()
      }
    }
  }

  Text {
    visible: (root.history.error || "") !== ""
    textFormat: Text.PlainText
    text: root.history.error || ""
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  EnergyChart {
    width: parent.width
    height: Style.space(110)
    points: root.history.points || []
    unit: root.history.unit || "W"
  }

  PanelSeparator {
    width: parent.width
  }

  Column {
    width: parent.width
    spacing: Style.space(2)

    Repeater {
      model: root.history.rows || []

      EnergyRow {
        width: parent.width
        maximum: Math.max.apply(null, [0.001].concat((root.history.rows || []).map(function(entry) { return entry.kwh })))
      }
    }
  }
}
