import QtQuick
import qs.Commons
import qs.Ui
import "CastModel.js" as CastModel

Column {
  id: root

  property var store: null
  property string monitor: ""
  property string targetAddress: ""

  readonly property var status: store.status
  readonly property var chromecast: status.chromecast
  readonly property var session: CastModel.activeSession(status)
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: linkField.activeFocus
  readonly property string chosenMonitor: monitor !== "" ? monitor : CastModel.focusedMonitor(status)
  readonly property var target: chromecast.devices.filter(function(device) { return device.address === targetAddress })[0] || chromecast.devices[0] || null

  spacing: Style.space(8)

  Item {
    width: parent.width
    height: Math.max(sectionTitle.implicitHeight, refreshButton.implicitHeight)

    Text {
      id: sectionTitle
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "CAST TO A CHROMECAST"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }

    CardIconButton {
      id: refreshButton
      visible: root.chromecast.installed
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      icon: ""
      onActivated: root.store.searchDevices()
    }
  }

  Text {
    visible: !root.chromecast.installed
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Install catt to cast to a Chromecast or Google TV."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Rectangle {
    visible: root.session !== null
    width: parent.width
    height: sessionColumn.implicitHeight + Style.space(20)
    radius: Style.cardRadius
    color: Util.alpha(Colors.blue, 0.1)
    border.width: 1
    border.color: Util.alpha(Colors.blue, 0.4)

    Column {
      id: sessionColumn
      anchors.centerIn: parent
      width: parent.width - Style.space(20)
      spacing: Style.space(8)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: CastModel.sessionTitle(root.status)
        color: Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      PanelSlider {
        width: parent.width
        minimum: 0
        maximum: 100
        step: 5
        integer: true
        value: 50
        fillColor: Colors.blue
        knobColor: Colors.foreground
        onReleased: function(value) { root.store.send(["volume", String(Math.round(value))]) }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Button {
          width: (parent.width - parent.spacing) / 2
          iconText: ""
          text: "Pause"
          fontSize: Style.font.bodySmall
          bordered: true
          onClicked: root.store.send(["pause"])
        }

        Button {
          width: (parent.width - parent.spacing) / 2
          iconText: ""
          text: "Stop casting"
          fontSize: Style.font.bodySmall
          bordered: true
          onClicked: root.store.send(["stop"])
        }
      }
    }
  }

  Item {
    visible: root.chromecast.installed && root.status.monitors.length > 1 && root.session === null
    width: parent.width
    height: monitorGroup.implicitHeight

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "Screen to mirror"
      color: Qt.darker(Colors.foreground, 1.3)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    ButtonGroup {
      id: monitorGroup
      anchors.right: parent.right
      options: CastModel.monitorOptions(root.status)
      value: root.chosenMonitor
      fontSize: Style.font.caption
      onChanged: function(value) { root.monitor = value }
    }
  }

  Text {
    visible: root.chromecast.installed && root.chromecast.devices.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.searching || !root.store.loaded ? "Looking for TVs..." : "No Chromecast found on this network"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.chromecast.installed ? root.chromecast.devices : []

    Rectangle {
      id: deviceRow

      required property var modelData

      readonly property bool casting: root.session !== null && root.session.device === modelData.address
      readonly property bool targeted: root.target !== null && root.target.address === modelData.address

      width: parent.width
      height: Math.max(deviceText.implicitHeight, mirrorButton.implicitHeight) + Style.space(12)
      radius: Style.cornerRadius
      color: casting ? Util.alpha(Colors.blue, 0.1) : Util.alpha(Colors.foreground, rowMouse.containsMouse ? 0.08 : 0.04)
      border.width: targeted && root.chromecast.devices.length > 1 ? 1 : 0
      border.color: Util.alpha(Colors.blue, 0.5)

      MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.targetAddress = deviceRow.modelData.address
      }

      Column {
        id: deviceText
        anchors.left: parent.left
        anchors.leftMargin: Style.space(10)
        anchors.right: buttonRow.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: "   " + deviceRow.modelData.name
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: [deviceRow.modelData.model, deviceRow.modelData.address].filter(function(part) { return part }).join("  ·  ")
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Row {
        id: buttonRow
        anchors.right: parent.right
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)

        Button {
          id: mirrorButton
          text: "Mirror"
          iconText: ""
          fontSize: Style.font.caption
          bordered: true
          selected: deviceRow.casting && root.status.chromecast.mirror.active === true
          onClicked: root.store.launch(["mirror", deviceRow.modelData.address, root.chosenMonitor])
        }

        Button {
          text: "File"
          iconText: ""
          fontSize: Style.font.caption
          bordered: true
          onClicked: root.store.launch(["pick-file", deviceRow.modelData.address])
        }
      }
    }
  }

  Row {
    visible: root.chromecast.installed && root.chromecast.devices.length > 0
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: linkField
      width: parent.width - parent.spacing - castLinkButton.width
      placeholderText: "Paste a link, like a YouTube video"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: castLinkButton.clicked()
    }

    Button {
      id: castLinkButton
      text: root.target && root.chromecast.devices.length > 1 ? "Cast to " + root.target.name.split(" ")[0] : "Cast link"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: {
        var link = linkField.text.trim()
        if (!CastModel.isLink(link) || !root.target) return
        root.store.launch(["cast", root.target.address, link])
        linkField.text = ""
      }
    }
  }

  Text {
    visible: root.session === null && CastModel.lastError(root.status) !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: CastModel.lastError(root.status)
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    visible: root.chromecast.installed
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Mirroring runs a few seconds behind, which suits slides and video. Use Moonlight for games."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
