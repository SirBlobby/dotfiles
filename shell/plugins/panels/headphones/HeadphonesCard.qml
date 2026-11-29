import QtQuick
import qs.Commons
import qs.Ui
import "HeadphonesModel.js" as HeadphonesModel

Card {
  id: root

  property bool opened: false

  signal openRequested()

  readonly property var info: store.info

  implicitWidth: Style.spaceReal(300)

  HeadphonesStore {
    id: store
    active: root.opened
  }

  Item {
    width: parent.width
    height: header.implicitHeight

    CardHeader {
      id: header
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "󰋋"
      title: root.info.name || "Headphones"
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: [typeof root.info.battery === "number" ? root.info.battery + "%" + (root.info.charging ? " charging" : "") : "", root.info.codec || ""]
        .filter(function(part) { return part !== "" }).join("  ·  ")
      color: (root.info.battery || 100) <= 20 ? Colors.urgent : Qt.darker(Colors.foreground, 1.5)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.openRequested()
    }
  }

  ButtonGroup {
    options: HeadphonesModel.MODE_OPTIONS
    value: root.info.mode || ""
    fontSize: Style.font.caption
    visible: store.daemonRunning
    opacity: store.connected ? 1 : 0.45
    onChanged: function(value) { if (store.connected) store.set("mode", value) }
  }

  Button {
    visible: !store.daemonRunning
    width: parent.width
    text: "Start headphones control"
    fontSize: Style.font.caption
    bordered: true
    onClicked: store.startDaemon()
  }

  Column {
    visible: store.connected && root.info.mode === "ambient"
    width: parent.width
    spacing: Style.spaceReal(4)

    PanelSlider {
      width: parent.width
      minimum: 0
      maximum: 20
      step: 1
      integer: true
      value: root.info.ambientLevel || 0
      fillColor: Colors.blue
      knobColor: Colors.foreground
      onReleased: function(value) { store.set("ambientLevel", Math.round(value)) }
    }

    SettingRow {
      width: parent.width
      title: "Focus on voice"
      checked: root.info.focusOnVoice === true
      onToggled: store.set("focusOnVoice", !root.info.focusOnVoice)
    }
  }

  Column {
    visible: store.connected
    width: parent.width

    SettingRow {
      width: parent.width
      title: "Equalizer"
      options: HeadphonesModel.EQUALIZER_OPTIONS
      value: root.info.equalizer || "off"
      controlWidth: Style.spaceReal(140)
      onPicked: function(value) { store.set("equalizer", value) }
    }

    SettingRow {
      width: parent.width
      title: "DSEE Extreme"
      checked: root.info.dsee === true
      onToggled: store.set("dsee", !root.info.dsee)
    }

    SettingRow {
      width: parent.width
      title: "Speak-to-Chat"
      checked: root.info.speakToChat === true
      onToggled: store.set("speak-to-chat", !root.info.speakToChat)
    }
  }

  Text {
    visible: !store.connected || (root.info.error || "") !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.info.error || HeadphonesModel.headerMeta(root.info)
    color: root.info.error ? Colors.urgent : Qt.darker(Colors.foreground, 1.5)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Button {
    width: parent.width
    text: "All headphone settings"
    fontSize: Style.font.caption
    bordered: true
    onClicked: root.openRequested()
  }
}
