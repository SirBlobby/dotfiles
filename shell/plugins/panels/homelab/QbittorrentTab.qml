import QtQuick
import qs.Commons
import qs.Ui
import "HomelabFormat.js" as HomelabFormat

Column {
  id: root

  property var status: ({})
  property var store: null

  readonly property var counts: status.counts || ({ downloading: 0, seeding: 0, paused: 0, error: 0 })
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: magnetField.activeFocus

  spacing: Style.space(12)

  Item {
    width: parent.width
    height: speedColumn.implicitHeight

    Column {
      id: speedColumn
      anchors.left: parent.left

      Text {
        textFormat: Text.PlainText
        text: " " + HomelabFormat.speed(root.status.downloadSpeed) + "     " + HomelabFormat.speed(root.status.uploadSpeed)
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.display
        font.bold: true
      }

      Text {
        textFormat: Text.PlainText
        text: [root.counts.downloading + " downloading", root.counts.seeding + " seeding", root.counts.paused + " paused",
               root.counts.error ? root.counts.error + " with errors" : ""].filter(function(part) { return part }).join("  ·  ")
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }

    Button {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      iconText: "\uf0e4"
      text: "Slow"
      tooltipText: "Alternative speed limits"
      fontSize: Style.font.caption
      bordered: true
      selected: root.status.alternativeSpeeds === true
      onClicked: root.store.torrent("toggle-alternative", "")
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    Button {
      width: (parent.width - parent.spacing) / 2
      iconText: ""
      text: "Pause all"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.torrent("pause", "all")
    }

    Button {
      width: (parent.width - parent.spacing) / 2
      iconText: ""
      text: "Resume all"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.torrent("resume", "all")
    }
  }

  Text {
    visible: (root.status.torrents || []).length === 0
    textFormat: Text.PlainText
    text: "No torrents"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.status.torrents || []

    Item {
      id: torrentRow

      required property var modelData

      readonly property bool paused: modelData.state === "paused"
      readonly property color stateColour: modelData.state === "error" ? Colors.urgent
        : (modelData.state === "downloading" ? Colors.blue : (modelData.state === "seeding" ? Colors.magenta : root.dimmed))

      width: parent.width
      height: torrentColumn.implicitHeight + Style.space(6)

      Column {
        id: torrentColumn
        anchors.left: parent.left
        anchors.right: toggleButton.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(3)

        Text {
          width: parent.width
          elide: Text.ElideMiddle
          textFormat: Text.PlainText
          text: torrentRow.modelData.name
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        Rectangle {
          width: parent.width
          height: Style.space(3)
          color: Util.alpha(Colors.foreground, 0.08)

          Rectangle {
            width: parent.width * torrentRow.modelData.progress
            height: parent.height
            color: torrentRow.stateColour
          }
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: {
            var item = torrentRow.modelData
            var parts = [Math.floor(item.progress * 100) + "%", HomelabFormat.bytes(item.size)]
            if (item.state === "downloading") parts.push(" " + HomelabFormat.speed(item.downloadSpeed), HomelabFormat.eta(item.etaSeconds) + " left")
            else if (item.uploadSpeed > 0) parts.push(" " + HomelabFormat.speed(item.uploadSpeed))
            else parts.push(item.state)
            return parts.join("  ·  ")
          }
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      CardIconButton {
        id: toggleButton
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        icon: torrentRow.paused ? "" : ""
        onActivated: root.store.torrent(torrentRow.paused ? "resume" : "pause", torrentRow.modelData.hash)
      }
    }
  }

  Text {
    visible: (root.status.total || 0) > (root.status.torrents || []).length
    textFormat: Text.PlainText
    text: "+" + ((root.status.total || 0) - (root.status.torrents || []).length) + " more in the Web UI"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  PanelSeparator {
    width: parent.width
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: magnetField
      width: parent.width - parent.spacing - addButton.width
      placeholderText: "Paste a magnet link"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: addButton.clicked()
    }

    Button {
      id: addButton
      iconText: ""
      text: "Add"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: {
        var link = magnetField.text.trim()
        if (link === "") return
        root.store.torrent("add", link)
        magnetField.text = ""
      }
    }
  }
}
