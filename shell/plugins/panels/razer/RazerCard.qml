import QtQuick
import qs.Commons
import qs.Ui
import "RazerModel.js" as RazerModel

Card {
  id: root

  property bool opened: false

  signal openRequested()

  readonly property var status: store.status

  implicitWidth: Style.spaceReal(300)
  visible: store.loaded && status.present

  RazerStore {
    id: store
    active: root.opened
  }

  Item {
    width: parent.width
    height: Math.max(header.implicitHeight, lightsSwitch.implicitHeight)

    CardHeader {
      id: header
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: ""
      availableWidth: parent.width - lightsSwitch.width - Style.spaceReal(8)
      title: String(root.status.name || "Razer").replace(/^Razer\s+/, "")
    }

    MouseArea {
      anchors.fill: header
      cursorShape: Qt.PointingHandCursor
      onClicked: root.openRequested()
    }

    ToggleSwitch {
      id: lightsSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: root.status.lightsOn
      onToggled: store.send(["lights", root.status.lightsOn ? "off" : "on"])
    }
  }

  Text {
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: RazerModel.summary(root.status)
    color: Qt.darker(Colors.foreground, 1.5)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  PanelSlider {
    visible: root.status.brightness !== null
    width: parent.width
    minimum: 0
    maximum: 100
    step: 5
    integer: true
    value: root.status.brightness || 0
    fillColor: Colors.blue
    knobColor: Colors.foreground
    onReleased: function(value) { store.setBrightness(value) }
  }

  Grid {
    width: parent.width
    columns: 2
    columnSpacing: Style.spaceReal(6)
    rowSpacing: Style.spaceReal(6)

    Repeater {
      model: RazerModel.effectOptions(root.status, RazerModel.CARD_EFFECTS)

      Button {
        required property var modelData

        width: (parent.width - parent.columnSpacing) / 2
        text: modelData.label
        fontSize: Style.font.caption
        bordered: true
        selected: root.status.effect === modelData.value
        onClicked: store.setEffect(modelData.value)
      }
    }
  }

  ColourSwatches {
    visible: RazerModel.usesColour(root.status)
    width: parent.width
    showThemeColours: false
    swatchSize: Style.spaceReal(22)
    value: root.status.colour
    onPicked: function(colour) { store.setColour(colour) }
  }

  Text {
    visible: store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Button {
    width: parent.width
    text: "All lighting settings"
    fontSize: Style.font.caption
    bordered: true
    onClicked: root.openRequested()
  }
}
