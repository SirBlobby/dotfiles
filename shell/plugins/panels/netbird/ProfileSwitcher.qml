import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property bool adding: false

  signal editingFinished()

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var profiles: store ? store.profiles : []

  function startAdding() {
    root.adding = true
    nameField.text = ""
    Qt.callLater(function() { nameField.forceActiveFocus() })
  }

  function finishAdding(save) {
    var name = nameField.text.trim()
    if (save && /^[A-Za-z0-9._-]+$/.test(name)) root.store.addProfile(name)
    root.adding = false
    root.editingFinished()
  }

  spacing: Style.space(8)

  PanelSectionHeader {
    text: "PROFILE"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.profiles

      Rectangle {
        id: profilePill

        required property var modelData
        required property int index

        readonly property bool hovered: pillMouse.containsMouse || removeMouse.containsMouse
        readonly property bool removable: !modelData.active && modelData.name !== "default"

        width: pillRow.implicitWidth + Style.space(20)
        height: pillRow.implicitHeight + Style.space(10)
        radius: Style.cornerRadius
        color: modelData.active ? Util.alpha(Colors.accent, 0.18) : Util.alpha(root.foreground, hovered ? 0.1 : 0.04)
        border.width: 1
        border.color: modelData.active ? Util.alpha(Colors.accent, 0.6) : Util.alpha(root.foreground, hovered ? 0.25 : 0.1)

        MouseArea {
          id: pillMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          enabled: !root.store.busy
          onClicked: root.store.selectProfile(profilePill.modelData.name)
        }

        Row {
          id: pillRow
          anchors.centerIn: parent
          spacing: Style.space(6)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: (profilePill.index < 9 ? (profilePill.index + 1) + "  " : "") + profilePill.modelData.name
            color: profilePill.modelData.active ? Colors.accent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            font.bold: profilePill.modelData.active
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: profilePill.removable && profilePill.hovered
            textFormat: Text.PlainText
            text: "✕"
            color: removeMouse.containsMouse ? Colors.urgent : root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption

            MouseArea {
              id: removeMouse
              anchors.fill: parent
              anchors.margins: -Style.space(4)
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              enabled: !root.store.busy
              onClicked: root.store.removeProfile(profilePill.modelData.name)
            }
          }
        }
      }
    }

    Button {
      visible: !root.adding
      text: "+ Add"
      fontSize: Style.font.caption
      bordered: true
      enabled: root.store && !root.store.busy
      foreground: root.foreground
      fontFamily: root.fontFamily
      onClicked: root.startAdding()
    }

    TextField {
      id: nameField
      visible: root.adding
      width: Style.space(160)
      placeholderText: "Profile name"
      foreground: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.finishAdding(true)
      Keys.onEscapePressed: root.finishAdding(false)
      onActiveFocusChanged: if (!activeFocus && root.adding) root.finishAdding(false)
    }
  }

  Text {
    visible: root.profiles.length > 1
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Switching disconnects, changes profile, and reconnects if you were connected. A new profile needs Sign in once."
    color: root.dimmed
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }
}
