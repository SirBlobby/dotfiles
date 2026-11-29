import QtQuick
import qs.Commons
import qs.Ui
import "NetBirdModel.js" as NetBirdModel

Card {
  id: root

  property bool opened: false
  property int maximumPeers: 4

  signal openRequested()

  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property var onlinePeers: store.peers.filter(function(peer) { return peer.online })
  readonly property var activeProfile: store.profiles.filter(function(profile) { return profile.active })[0] || null
  readonly property bool connecting: store.daemonStatus === "Connecting"
  readonly property color stateColor: store.connected
    ? Colors.accent
    : (store.needsLogin || store.daemonStatus === "DaemonDown" ? Colors.urgent : dimmed)
  readonly property string detailText: {
    var parts = []
    if (store.status.netbirdIp) parts.push(String(store.status.netbirdIp).split("/")[0])
    if (activeProfile) parts.push(activeProfile.name)
    return parts.join("  ·  ")
  }

  function primaryAction() {
    if (store.busy || !store.installed) return
    if (store.needsLogin) store.signIn()
    else if (store.connected || root.connecting) store.disconnect()
    else store.connect()
  }

  implicitWidth: Style.spaceReal(300)
  border.color: cardHover.hovered ? Colors.accent : borderColor

  NetBirdStore {
    id: store
    active: root.opened
  }

  HoverHandler {
    id: cardHover
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    onTapped: root.openRequested()
  }

  Item {
    width: parent.width
    height: Math.max(header.implicitHeight, connectionSwitch.implicitHeight)

    CardHeader {
      id: header
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "󰢭"
      title: "NetBird"
    }

    ToggleSwitch {
      id: connectionSwitch
      visible: store.installed && !store.needsLogin && store.loaded
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      checked: store.connected || root.connecting
      busy: store.busy
      onToggled: root.primaryAction()
    }

    Button {
      visible: store.installed && store.needsLogin
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: "Sign in"
      fontSize: Style.font.caption
      bordered: true
      onClicked: store.signIn()
    }
  }

  Row {
    width: parent.width
    spacing: Style.spaceReal(6)

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.spaceReal(7)
      height: width
      radius: width / 2
      color: root.stateColor
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: !store.installed ? "Not installed" : (store.loaded ? NetBirdModel.stateLabel(store.daemonStatus) : "Checking...")
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
    }

    Text {
      visible: store.connected
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.onlinePeers.length + "/" + store.peers.length + " peers"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Text {
    visible: root.detailText !== ""
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: root.detailText
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Repeater {
    model: store.connected ? root.onlinePeers.slice(0, root.maximumPeers) : []

    Rectangle {
      id: peerRow

      required property var modelData

      width: parent.width
      height: peerName.implicitHeight + Style.spaceReal(6)
      radius: Style.cornerRadius
      color: peerMouse.containsMouse ? Util.alpha(Colors.foreground, 0.08) : "transparent"

      Text {
        id: peerName
        anchors.left: parent.left
        anchors.leftMargin: Style.spaceReal(4)
        anchors.right: peerInfo.left
        anchors.rightMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: peerRow.modelData.name
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: peerInfo
        anchors.right: parent.right
        anchors.rightMargin: Style.spaceReal(4)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: peerMouse.containsMouse ? "copy IP" : (peerRow.modelData.latency || peerRow.modelData.connectionType)
        color: peerMouse.containsMouse ? Colors.accent : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      MouseArea {
        id: peerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: store.copy(peerRow.modelData.address)
      }
    }
  }

  Text {
    visible: store.connected && root.onlinePeers.length > root.maximumPeers
    textFormat: Text.PlainText
    text: "+" + (root.onlinePeers.length - root.maximumPeers) + " more online"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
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
}
