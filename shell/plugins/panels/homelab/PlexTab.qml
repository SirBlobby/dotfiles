import QtQuick
import qs.Commons
import qs.Ui
import "HomelabFormat.js" as HomelabFormat

Column {
  id: root

  property var status: ({})

  readonly property var sessions: status.sessions || []
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  component SectionLabel: Text {
    textFormat: Text.PlainText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  spacing: Style.space(12)

  SectionLabel { text: "NOW PLAYING  ·  " + root.sessions.length }

  Text {
    visible: root.sessions.length === 0
    textFormat: Text.PlainText
    text: "Nobody is watching right now"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.sessions

    Rectangle {
      id: sessionRow

      required property var modelData

      width: parent.width
      height: sessionColumn.implicitHeight + Style.space(18)
      radius: Style.cornerRadius
      color: Util.alpha(Colors.foreground, 0.05)

      Column {
        id: sessionColumn
        anchors.centerIn: parent
        width: parent.width - Style.space(20)
        spacing: Style.space(5)

        Item {
          width: parent.width
          height: sessionTitle.implicitHeight

          Text {
            id: sessionTitle
            anchors.left: parent.left
            anchors.right: decisionChip.left
            anchors.rightMargin: Style.space(8)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: (sessionRow.modelData.state === "paused" ? "  " : "  ") + sessionRow.modelData.title
            color: Colors.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }

          Rectangle {
            id: decisionChip
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: decisionText.implicitWidth + Style.space(10)
            height: decisionText.implicitHeight + Style.space(4)
            radius: Style.cornerRadius
            color: Util.alpha(sessionRow.modelData.transcode ? Colors.magenta : Colors.blue, 0.18)

            Text {
              id: decisionText
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: sessionRow.modelData.transcode ? "Transcode" : "Direct"
              color: sessionRow.modelData.transcode ? Colors.magenta : Colors.blue
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
            }
          }
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: [sessionRow.modelData.detail, sessionRow.modelData.user, sessionRow.modelData.player].filter(function(part) { return part }).join("  ·  ")
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        Rectangle {
          width: parent.width
          height: Style.space(4)
          color: Util.alpha(Colors.foreground, 0.08)

          Rectangle {
            width: parent.width * sessionRow.modelData.progress
            height: parent.height
            color: sessionRow.modelData.state === "paused" ? root.dimmed : Colors.blue
          }
        }

        Text {
          textFormat: Text.PlainText
          text: sessionRow.modelData.remainingMinutes + " min left" + (sessionRow.modelData.bandwidthKbps ? "  ·  " + (sessionRow.modelData.bandwidthKbps / 1000).toFixed(1) + " Mbps" : "")
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel { text: "LIBRARIES" }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.status.libraries || []

      Rectangle {
        id: libraryChip

        required property var modelData

        width: libraryText.implicitWidth + Style.space(16)
        height: libraryText.implicitHeight + Style.space(8)
        radius: Style.cornerRadius
        color: Util.alpha(Colors.foreground, 0.06)

        Text {
          id: libraryText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: libraryChip.modelData.title + "  " + HomelabFormat.count(libraryChip.modelData.count)
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  PanelSeparator {
    width: parent.width
  }

  SectionLabel { text: "RECENTLY ADDED" }

  Repeater {
    model: root.status.recent || []

    Item {
      id: recentRow

      required property var modelData

      width: parent.width
      height: recentTitle.implicitHeight + Style.space(4)

      Text {
        id: recentTitle
        anchors.left: parent.left
        anchors.right: recentAge.left
        anchors.rightMargin: Style.space(10)
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: recentRow.modelData.title + (recentRow.modelData.detail ? "  ·  " + recentRow.modelData.detail : "")
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: recentAge
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: HomelabFormat.ago(recentRow.modelData.addedAt)
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}
