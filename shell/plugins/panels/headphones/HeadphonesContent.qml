import QtQuick
import qs.Commons
import qs.Ui
import "HeadphonesModel.js" as HeadphonesModel

Column {
  id: root

  property var store: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  signal closeRequested()

  readonly property var info: store ? store.info : HeadphonesModel.emptyState()
  readonly property bool live: info.connected === true
  readonly property color dimmed: Qt.darker(foreground, 1.4)

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: root.fontFamily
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
      color: Util.alpha(Colors.blue, 0.2)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "󰋋"
        color: Colors.blue
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: closeButton.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.info.name || "WH-1000XM4"
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        font.bold: true
      }

      SectionLabel {
        width: parent.width
        elide: Text.ElideRight
        text: HeadphonesModel.headerMeta(root.info).toUpperCase()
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
    visible: (root.info.error || "") !== "" || (root.store && root.store.lastError !== "")
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.info.error || (root.store ? root.store.lastError : "")
    color: Colors.urgent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  Button {
    visible: root.info.daemon !== true
    width: parent.width
    text: "Start headphones control"
    bordered: true
    onClicked: root.store.startDaemon()
  }

  SectionLabel { text: "LISTENING" }

  ButtonGroup {
    anchors.horizontalCenter: parent.horizontalCenter
    options: HeadphonesModel.MODE_OPTIONS
    value: root.info.mode || ""
    fontFamily: root.fontFamily
    opacity: root.live ? 1 : 0.45
    onChanged: function(value) { if (root.live) root.store.set("mode", value) }
  }

  Column {
    visible: root.live && root.info.mode === "ambient"
    width: parent.width
    spacing: Style.space(6)

    Item {
      width: parent.width
      height: levelLabel.implicitHeight

      Text {
        id: levelLabel
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        textFormat: Text.PlainText
        text: "Ambient level"
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
      }

      Text {
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        textFormat: Text.PlainText
        text: String(root.info.ambientLevel)
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
      }
    }

    PanelSlider {
      x: Style.space(8)
      width: parent.width - Style.space(16)
      minimum: 0
      maximum: 20
      step: 1
      integer: true
      value: root.info.ambientLevel || 0
      fillColor: Colors.blue
      knobColor: root.foreground
      onReleased: function(value) { root.store.set("ambientLevel", Math.round(value)) }
    }

    SettingRow {
      width: parent.width
      title: "Focus on voice"
      checked: root.info.focusOnVoice === true
      foreground: root.foreground
      fontFamily: root.fontFamily
      onToggled: root.store.set("focusOnVoice", !root.info.focusOnVoice)
    }
  }

  PanelSeparator { foreground: root.foreground }

  SectionLabel { text: "SOUND" }

  SettingRow {
    width: parent.width
    title: "Equalizer"
    options: HeadphonesModel.EQUALIZER_OPTIONS
    value: root.info.equalizer || "off"
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onPicked: function(value) { root.store.set("equalizer", value) }
  }

  SettingRow {
    width: parent.width
    title: "DSEE Extreme"
    detail: "Upscale compressed audio"
    checked: root.info.dsee === true
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onToggled: root.store.set("dsee", !root.info.dsee)
  }

  PanelSeparator { foreground: root.foreground }

  SectionLabel { text: "SPEAK-TO-CHAT" }

  SettingRow {
    width: parent.width
    title: "Speak-to-Chat"
    detail: "Pause playback when you start talking"
    checked: root.info.speakToChat === true
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onToggled: root.store.set("speak-to-chat", !root.info.speakToChat)
  }

  PanelSeparator { foreground: root.foreground }

  SectionLabel { text: "HEADPHONES" }

  SettingRow {
    width: parent.width
    title: "Pause when taken off"
    checked: root.info.pauseWhenTakenOff === true
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onToggled: root.store.set("pause-when-taken-off", !root.info.pauseWhenTakenOff)
  }

  SettingRow {
    width: parent.width
    title: "Voice guidance"
    checked: root.info.voiceGuidance === true
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onToggled: root.store.set("voice-guidance", !root.info.voiceGuidance)
  }

  SettingRow {
    width: parent.width
    title: "Power off"
    options: HeadphonesModel.POWER_OFF_OPTIONS
    value: root.info.autoPowerOff || "never"
    available: root.live
    foreground: root.foreground
    fontFamily: root.fontFamily
    onPicked: function(value) { root.store.set("auto-power-off", value) }
  }

  SettingRow {
    width: parent.width
    title: "Session: " + (root.info.session || "disconnected")
    detail: root.info.holdSession ? "Turn off to hand the control session to a phone" : "Turn on to take the control session back"
    checked: root.info.holdSession === true
    available: root.info.daemon === true
    foreground: root.foreground
    fontFamily: root.fontFamily
    onToggled: root.store.set("hold", !root.info.holdSession)
  }

  Text {
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    textFormat: Text.PlainText
    text: HeadphonesModel.footerText(root.info)
    color: footerMouse.containsMouse ? Colors.blue : root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption

    MouseArea {
      id: footerMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.store.set("logging", HeadphonesModel.nextLogging(root.info.logging))
    }
  }
}
