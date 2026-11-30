import QtQuick
import qs.Commons
import qs.Ui
import "RazerModel.js" as RazerModel

Column {
  id: root

  property var store: null

  signal closeRequested()

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool live: status.present && status.lightsOn
  readonly property bool editing: hexField.activeFocus

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  component SettingLine: Item {
    property alias title: lineTitle.text
    default property alias control: controlSlot.data

    width: parent.width
    implicitHeight: Math.max(lineTitle.implicitHeight, controlSlot.childrenRect.height)

    Text {
      id: lineTitle
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      color: Qt.darker(Colors.foreground, 1.3)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    Item {
      id: controlSlot
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: childrenRect.width
      height: childrenRect.height
    }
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
      color: Util.alpha(root.live && RazerModel.usesColour(root.status) ? root.status.colour : Colors.blue, 0.2)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: ""
        color: root.live && RazerModel.usesColour(root.status) ? root.status.colour : Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: lightsSwitch.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.status.name || "Razer"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      SectionLabel {
        width: parent.width
        elide: Text.ElideRight
        text: root.status.present ? RazerModel.metaText(root.status).toUpperCase() : (root.store.loaded ? RazerModel.summary(root.status) : "Checking...")
      }
    }

    ToggleSwitch {
      id: lightsSwitch
      visible: root.status.present
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      checked: root.status.lightsOn
      onToggled: root.store.send(["lights", root.status.lightsOn ? "off" : "on"])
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
    visible: root.store.actionMessage !== "" || (root.store.loaded && !root.status.present)
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage || RazerModel.summary(root.status)
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Column {
    visible: root.status.present
    width: parent.width
    spacing: Style.space(14)

    Column {
      visible: root.status.brightness !== null
      width: parent.width
      spacing: Style.space(6)

      Item {
        width: parent.width
        height: brightnessLabel.implicitHeight

        SectionLabel {
          id: brightnessLabel
          text: "BRIGHTNESS"
        }

        SectionLabel {
          anchors.right: parent.right
          text: (root.status.brightness || 0) + "%"
        }
      }

      PanelSlider {
        width: parent.width
        minimum: 0
        maximum: 100
        step: 5
        integer: true
        value: root.status.brightness || 0
        fillColor: Colors.blue
        knobColor: Colors.foreground
        onReleased: function(value) { root.store.setBrightness(value) }
      }
    }

    SectionLabel { text: "EFFECT" }

    Grid {
      width: parent.width
      columns: 4
      columnSpacing: Style.space(6)
      rowSpacing: Style.space(6)

      Repeater {
        model: RazerModel.effectOptions(root.status)

        Button {
          required property var modelData

          width: (parent.width - parent.columnSpacing * 3) / 4
          text: modelData.label
          fontSize: Style.font.bodySmall
          bordered: true
          selected: root.status.effect === modelData.value
          onClicked: root.store.setEffect(modelData.value)
        }
      }
    }

    SettingLine {
      visible: root.status.effect === "wave"
      title: "Direction"

      ButtonGroup {
        options: RazerModel.DIRECTION_OPTIONS
        value: root.status.direction
        fontSize: Style.font.caption
        onChanged: function(value) {
          root.store.preview({ direction: value })
          root.store.send(["direction", value])
        }
      }
    }

    SettingLine {
      visible: RazerModel.hasSpeed(root.status)
      title: "Speed"

      ButtonGroup {
        options: RazerModel.SPEED_OPTIONS
        value: root.status.speed
        fontSize: Style.font.caption
        onChanged: function(value) {
          root.store.preview({ speed: value })
          root.store.send(["speed", value])
        }
      }
    }

    SettingLine {
      visible: RazerModel.canRandom(root.status)
      title: "Random colours"

      ToggleSwitch {
        checked: root.status.random
        onToggled: {
          root.store.preview({ random: !root.status.random })
          root.store.send(["random", root.status.random ? "on" : "off"])
        }
      }
    }

    Column {
      visible: RazerModel.usesColour(root.status) || root.status.effect === "spectrum" || root.status.effect === "wave" || root.status.effect === "none"
      width: parent.width
      spacing: Style.space(8)

      SectionLabel { text: "COLOUR" }

      ColourSwatches {
        width: parent.width
        value: RazerModel.usesColour(root.status) ? root.status.colour : ""
        onPicked: function(colour) { root.store.setColour(colour) }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: hexField.height
          height: width
          radius: Style.cornerRadius
          color: hexField.acceptableInput ? "#" + hexField.text.replace("#", "") : root.status.colour
          border.width: 1
          border.color: Util.alpha(Colors.foreground, 0.25)
        }

        TextField {
          id: hexField
          width: parent.width - parent.spacing - height
          placeholderText: "Hex colour, like ff6a00"
          text: root.status.colour.replace("#", "")
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          validator: RegularExpressionValidator { regularExpression: /#?[0-9a-fA-F]{6}/ }
          onAccepted: root.store.setColour("#" + text.replace("#", "").toLowerCase())
        }
      }
    }

    PanelSeparator {
      visible: root.status.gameMode !== null
      width: parent.width
    }

    SettingLine {
      visible: root.status.gameMode !== null
      title: "Game mode  ·  turns off the Windows key"

      ToggleSwitch {
        checked: root.status.gameMode === true
        onToggled: {
          var next = root.status.gameMode !== true
          root.store.preview({ gameMode: next })
          root.store.send(["game-mode", next ? "on" : "off"])
        }
      }
    }

    Row {
      visible: root.status.devices.length > 1
      width: parent.width
      spacing: Style.space(6)

      Repeater {
        model: root.status.devices

        Button {
          required property var modelData

          text: modelData.name
          fontSize: Style.font.caption
          bordered: true
          selected: modelData.serial === root.status.serial
          onClicked: root.store.send(["select", modelData.serial])
        }
      }
    }
  }
}
