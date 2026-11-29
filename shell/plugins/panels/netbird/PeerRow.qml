import QtQuick
import qs.Commons
import "NetBirdModel.js" as NetBirdModel

Rectangle {
  id: root

  property var peer: ({})
  property double nowMs: Date.now()
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  signal copyRequested(string text)

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string detailText: {
    var parts = []
    if (peer.online) {
      if (peer.connectionType) parts.push(peer.connectionType)
      if (peer.latency) parts.push(peer.latency)
      parts.push("↓ " + NetBirdModel.formatBytes(peer.received) + "  ↑ " + NetBirdModel.formatBytes(peer.sent))
    } else {
      var since = NetBirdModel.sinceText(peer.lastSeen, nowMs)
      parts.push(since !== "" ? "Offline · " + since : "Offline")
    }
    return parts.join("   ·   ")
  }

  height: rowColumn.implicitHeight + Style.space(14)
  radius: Style.cornerRadius
  color: rowMouse.containsMouse ? Util.alpha(foreground, 0.07) : Util.alpha(foreground, 0.03)

  Rectangle {
    id: statusDot
    anchors.left: parent.left
    anchors.leftMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(8)
    height: width
    radius: width / 2
    color: root.peer.online ? Colors.accent : Util.alpha(root.foreground, 0.25)
  }

  Column {
    id: rowColumn
    anchors.left: statusDot.right
    anchors.right: parent.right
    anchors.leftMargin: Style.space(12)
    anchors.rightMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    Item {
      width: parent.width
      height: nameText.implicitHeight

      Text {
        id: nameText
        anchors.left: parent.left
        anchors.right: addressText.left
        anchors.rightMargin: Style.space(8)
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.peer.name
        color: root.peer.online ? root.foreground : root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        id: addressText
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: rowMouse.containsMouse ? "Copy " + root.peer.address : root.peer.address
        color: rowMouse.containsMouse ? Colors.accent : root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    Text {
      width: parent.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.detailText
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  MouseArea {
    id: rowMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.copyRequested(root.peer.address)
  }
}
