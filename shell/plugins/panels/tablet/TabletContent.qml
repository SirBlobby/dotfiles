import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null
  property bool keepRatio: false

  signal closeRequested()

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property var mappingOptions: [{ value: "all", label: "All screens" }, { value: "follow", label: "Follow focus" }]
    .concat((status.monitors || []).map(function(monitor) { return { value: monitor.name, label: monitor.name } }))
  readonly property var rotationOptions: [
    { value: "0", label: "Normal" },
    { value: "180", label: "Left handed" },
    { value: "90", label: "90°" },
    { value: "270", label: "270°" }
  ]
  readonly property var presetOptions: [
    { value: "full", label: "Full" },
    { value: "large", label: "75%" },
    { value: "medium", label: "50%" },
    { value: "small", label: "35%" },
    { value: "ratio", label: "Match screen" }
  ]

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  spacing: Style.space(14)

  Item {
    width: parent.width
    height: Math.max(heroTile.height, heroText.implicitHeight)

    Rectangle {
      id: heroTile
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(44)
      height: width
      radius: Style.cornerRadius
      color: Util.alpha(root.status.connected ? Colors.blue : Colors.foreground, 0.15)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "󰏫"
        color: root.status.connected ? Colors.blue : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: root.status.model || "Drawing tablet"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Row {
        spacing: Style.space(6)

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(7)
          height: width
          radius: width / 2
          color: root.status.connected ? Colors.accent : root.dimmed
        }

        SectionLabel {
          text: (root.status.connected ? "Connected" : "Not connected  ·  settings apply when you plug it in").toUpperCase()
        }
      }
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
    visible: root.store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  SectionLabel { text: "SCREEN" }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.mappingOptions

      Button {
        required property var modelData

        text: modelData.label
        fontSize: Style.font.bodySmall
        bordered: true
        selected: (root.status.mapping || {}).mode === modelData.value
        onClicked: root.store.setMapping(modelData.value)
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  Item {
    width: parent.width
    height: areaLabel.implicitHeight

    SectionLabel {
      id: areaLabel
      text: "ACTIVE AREA"
    }

    SectionLabel {
      anchors.right: parent.right
      text: (root.status.tabletWidth || 152.4).toFixed(0) + " × " + (root.status.tabletHeight || 101.6).toFixed(0) + " MM TABLET"
    }
  }

  AreaEditor {
    width: parent.width
    tabletWidth: root.status.tabletWidth || 152.4
    tabletHeight: root.status.tabletHeight || 101.6
    area: root.status.area
    screenRatio: root.status.screenRatio || 16 / 9
    keepRatio: root.keepRatio
    onAreaChosen: function(x, y, width, height) { root.store.setArea(x, y, width, height) }
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Drag the box to move the area, and the dot to resize it. A smaller area means less hand movement."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.presetOptions

      Button {
        required property var modelData

        text: modelData.label
        fontSize: Style.font.bodySmall
        bordered: true
        onClicked: root.store.tablet(["preset", modelData.value])
      }
    }
  }

  Item {
    width: parent.width
    height: Math.max(ratioText.implicitHeight, ratioSwitch.implicitHeight)

    Text {
      id: ratioText
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "Keep the screen's shape while resizing"
      color: Qt.darker(Colors.foreground, 1.3)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    ToggleSwitch {
      id: ratioSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.keepRatio
      onToggled: root.keepRatio = !root.keepRatio
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel { text: "ORIENTATION" }

  ButtonGroup {
    options: root.rotationOptions
    value: root.status.rotation || "0"
    fontSize: Style.font.bodySmall
    onChanged: function(value) {
      root.store.status = Object.assign({}, root.store.status, { rotation: value })
      root.store.tablet(["rotation", value])
    }
  }

  Item {
    width: parent.width
    height: Math.max(relativeText.implicitHeight, relativeSwitch.implicitHeight)

    Column {
      id: relativeText
      anchors.left: parent.left
      anchors.right: relativeSwitch.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter

      Text {
        textFormat: Text.PlainText
        text: "Mouse mode"
        color: Qt.darker(Colors.foreground, 1.3)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: "The pen moves the pointer from where it is, like a mouse, instead of jumping to the matching spot."
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }

    ToggleSwitch {
      id: relativeSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.status.relative === true
      onToggled: {
        var next = root.status.relative !== true
        root.store.status = Object.assign({}, root.store.status, { relative: next })
        root.store.tablet(["relative", next ? "on" : "off"])
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  Item {
    width: parent.width
    height: testLabel.implicitHeight

    SectionLabel {
      id: testLabel
      text: "TEST"
    }

    SectionLabel {
      anchors.right: parent.right
      text: "PRESSURE " + Math.round(testCanvas.pressure * 100) + "%"
    }
  }

  TestCanvas {
    id: testCanvas
    width: parent.width
    height: Style.space(140)
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    Button {
      width: (parent.width - parent.spacing) / 2
      iconText: ""
      text: "Clear drawing"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: testCanvas.clear()
    }

    Button {
      width: (parent.width - parent.spacing) / 2
      iconText: ""
      text: "Reset settings"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.tablet(["reset"])
    }
  }
}
