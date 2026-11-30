import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property int outputVolume: 0
  property bool outputMuted: false
  property int inputVolume: 0
  property bool inputMuted: false

  signal commandRequested(string command)
  signal outputVolumeRequested(int value)
  signal inputVolumeRequested(int value)
  signal panelRequested(string pluginId)
  signal appRequested(string command)

  spacing: Style.spaceReal(12)

  SliderRow {
    width: parent.width
    icon: root.outputMuted ? "" : ""
    dimmed: root.outputMuted
    value: root.outputVolume
    onIconActivated: root.commandRequested("pamixer --toggle-mute")
    onValueRequested: function(next) { root.outputVolumeRequested(next) }
  }

  SliderRow {
    width: parent.width
    icon: root.inputMuted ? "" : ""
    dimmed: root.inputMuted
    value: root.inputVolume
    onIconActivated: root.commandRequested("pamixer --default-source --toggle-mute")
    onValueRequested: function(next) { root.inputVolumeRequested(next) }
  }

  MediaPlayer {
    width: parent.width
    active: root.visible
  }

  Row {
    width: parent.width
    spacing: Style.spaceReal(6)

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "Audio devices"
      iconText: ""
      bordered: true
      fontSize: Style.font.bodySmall
      onClicked: root.panelRequested("blob.audio")
    }

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "Mixer"
      iconText: ""
      bordered: true
      fontSize: Style.font.bodySmall
      onClicked: root.appRequested("pavucontrol")
    }
  }
}
