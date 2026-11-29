import QtQuick
import qs.Commons
import qs.Ui
import "RecorderModel.js" as RecorderModel

Column {
  id: root

  property var store: null

  signal closeRequested()

  readonly property var status: store ? store.status : RecorderModel.emptyStatus()
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  property bool choosingSource: false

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
      color: Util.alpha(Colors.blue, 0.2)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "󰍬"
        color: Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: settingsButton.left
      anchors.rightMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: "Voice Recorder"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      SectionLabel {
        width: parent.width
        elide: Text.ElideRight
        text: ("Input  ·  " + RecorderModel.formatText(root.status)).toUpperCase()
      }
    }

    CardIconButton {
      id: settingsButton
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(4)
      anchors.top: parent.top
      icon: ""
      active: root.choosingSource
      onActivated: root.choosingSource = !root.choosingSource
    }

    CardIconButton {
      id: closeButton
      anchors.right: parent.right
      anchors.top: parent.top
      icon: ""
      onActivated: root.closeRequested()
    }
  }

  Column {
    visible: root.choosingSource
    width: parent.width
    spacing: Style.space(2)

    SectionLabel { text: "MICROPHONE" }

    Repeater {
      model: root.status.sources

      Rectangle {
        id: sourceRow

        required property var modelData

        readonly property bool chosen: root.status.source && root.status.source.name === modelData.name

        width: parent.width
        height: sourceName.implicitHeight + Style.space(10)
        radius: Style.cornerRadius
        color: sourceMouse.containsMouse ? Util.alpha(Colors.foreground, 0.08) : (chosen ? Util.alpha(Colors.blue, 0.12) : "transparent")

        Text {
          id: sourceName
          anchors.left: parent.left
          anchors.leftMargin: Style.space(8)
          anchors.right: parent.right
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: (sourceRow.chosen ? "󰄬  " : "") + sourceRow.modelData.description
          color: sourceRow.chosen ? Colors.blue : Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        MouseArea {
          id: sourceMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.store.send(["source", sourceRow.modelData.name])
            root.choosingSource = false
          }
        }
      }
    }
  }

  Rectangle {
    width: parent.width
    height: timerColumn.implicitHeight + Style.space(28)
    radius: Style.cardRadius
    color: Util.alpha(root.status.recording ? Colors.urgent : Colors.blue, 0.08)
    border.width: 1
    border.color: Util.alpha(root.status.recording ? Colors.urgent : Colors.blue, 0.3)

    Column {
      id: timerColumn
      anchors.centerIn: parent
      width: parent.width - Style.space(28)
      spacing: Style.space(6)

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        text: RecorderModel.clock(root.store ? root.store.shownSeconds : 0)
        color: root.status.recording ? Colors.urgent : Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.display * 2
        font.bold: true
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(8)
          height: width
          radius: width / 2
          color: root.status.recording ? Colors.urgent : Colors.blue

          SequentialAnimation on opacity {
            running: root.status.recording
            loops: Animation.Infinite
            NumberAnimation { to: 0.2; duration: 600 }
            NumberAnimation { to: 1; duration: 600 }
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: RecorderModel.stateText(root.status)
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.status.source ? root.status.source.description : "No microphone found"
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  RecorderButton {
    width: parent.width
    filled: true
    tint: root.status.recording ? Colors.urgent : Colors.blue
    icon: root.status.recording ? "󰓛" : "󰑊"
    text: root.status.recording ? "Stop recording" : "Start recording"
    onClicked: root.store.toggleRecording()
  }

  RecorderCleanMic {
    width: parent.width
    status: root.status
    onToggleRequested: root.store.send(["clean", root.status.clean.active ? "off" : "on"])
  }

  PanelSeparator {
    width: parent.width
  }

  Item {
    width: parent.width
    height: Math.max(recordingsLabel.implicitHeight, folderButton.implicitHeight)

    SectionLabel {
      id: recordingsLabel
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: "RECORDINGS  ·  " + root.status.recordings.length
    }

    CardIconButton {
      id: folderButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      icon: ""
      onActivated: root.store.send(["folder"])
    }
  }

  Text {
    visible: root.status.recordings.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "No recordings yet. They are saved to " + (root.status.folder || "~/Music/Recordings") + "."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Column {
    width: parent.width
    spacing: Style.space(4)

    Repeater {
      model: root.status.recordings

      RecordingRow {
        id: recordingRow
        width: parent.width
        playing: root.status.playingFile === recordingRow.modelData.file ? root.status.playing : ""
        onPlayRequested: function(which) { root.store.togglePlayback(which, recordingRow.modelData.file) }
        onDeleteRequested: root.store.send(["delete", recordingRow.modelData.file])
      }
    }
  }
}
