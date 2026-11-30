import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null

  signal backRequested()

  readonly property var options: store.status.settings || {}
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: tariffField.activeFocus || symbolField.activeFocus || decimalsField.activeFocus
    || baselineField.activeFocus || efficiencyField.activeFocus

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: Colors.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  component Hint: Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  component FieldRow: Item {
    property alias title: rowTitle.text
    property alias hint: rowHint.text
    property alias suffix: rowSuffix.text
    default property alias field: fieldSlot.data

    width: parent.width
    implicitHeight: fieldSlot.height + rowHint.implicitHeight + Style.space(4)

    Text {
      id: rowTitle
      anchors.left: parent.left
      anchors.verticalCenter: fieldSlot.verticalCenter
      textFormat: Text.PlainText
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Item {
      id: fieldSlot
      anchors.left: parent.left
      anchors.leftMargin: parent.width * 0.32
      width: parent.width * 0.4
      height: childrenRect.height
    }

    Text {
      id: rowSuffix
      anchors.left: fieldSlot.right
      anchors.leftMargin: Style.space(8)
      anchors.verticalCenter: fieldSlot.verticalCenter
      textFormat: Text.PlainText
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Text {
      id: rowHint
      anchors.top: fieldSlot.bottom
      anchors.topMargin: Style.space(4)
      anchors.left: parent.left
      textFormat: Text.PlainText
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  spacing: Style.space(14)

  Item {
    width: parent.width
    height: backButton.implicitHeight

    CardIconButton {
      id: backButton
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: ""
      onActivated: root.backRequested()
    }

    SectionLabel {
      anchors.left: backButton.right
      anchors.leftMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      text: "SETTINGS"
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

  SectionLabel { text: "PRICE" }

  Hint { text: "Changing these re-prices every stored day straight away. Press Enter in a field to save it." }

  FieldRow {
    title: "Tariff"
    suffix: "per kWh"
    hint: "price of one kWh"

    TextField {
      id: tariffField
      width: parent.width
      text: String(root.options.tariff !== undefined ? root.options.tariff : "")
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.store.setOption("tariff", text.trim())
    }
  }

  FieldRow {
    title: "Currency"
    hint: ""

    Dropdown {
      width: parent.width
      showLabel: false
      options: root.store.status.currencies || []
      value: root.options.currency || "USD"
      onChanged: function(value) { root.store.setOption("currency", value) }
    }
  }

  FieldRow {
    title: "Symbol"
    hint: "overrides the currency symbol; empty means automatic"

    TextField {
      id: symbolField
      width: parent.width
      text: root.options.symbol || ""
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.store.setOption("symbol", text.trim())
    }
  }

  FieldRow {
    title: "Decimals"
    hint: "decimal places for money, or auto"

    TextField {
      id: decimalsField
      width: parent.width
      text: String(root.options.decimals || "auto")
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.store.setOption("decimals", text.trim())
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel { text: "ESTIMATE" }

  Hint {
    text: "CPU and graphics come from the processor's own energy counters, and the NVIDIA card reports its own draw while it is awake. Baseline and power supply efficiency stand in for the screen, fans and the rest, so the total is within about 15 to 20% of a wall meter. On battery the battery's own reading is used, which is exact. Trends are accurate either way."
  }

  FieldRow {
    title: "Baseline"
    suffix: "W"
    hint: "estimated draw of everything without a sensor"

    TextField {
      id: baselineField
      width: parent.width
      text: String(root.options.baseline !== undefined ? root.options.baseline : "")
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.store.setOption("baseline", text.trim())
    }
  }

  FieldRow {
    title: "PSU efficiency"
    hint: "charger efficiency, 0.3 to 1.0"

    TextField {
      id: efficiencyField
      width: parent.width
      text: String(root.options.efficiency !== undefined ? root.options.efficiency : "")
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.store.setOption("efficiency", text.trim())
    }
  }

  Hint {
    text: "Sensors in use: " + ((root.store.status.sensors || []).join(", ") || "none")
  }
}
