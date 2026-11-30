import QtQuick
import qs.Commons
import qs.Ui
import "CastModel.js" as CastModel

Column {
  id: root

  property var store: null

  signal closeRequested()

  readonly property var status: store.status
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: chromecastSection.editing

  spacing: Style.space(16)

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
        text: "󰄘"
        color: Colors.blue
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: "Cast and share"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: (root.status.localAddress ? "THIS PC  ·  " + root.status.localAddress : "").toUpperCase()
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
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
    visible: root.store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  SharesSection {
    width: parent.width
    store: root.store
  }

  PanelSeparator {
    width: parent.width
  }

  ChromecastSection {
    id: chromecastSection
    width: parent.width
    store: root.store
  }

  PanelSeparator {
    width: parent.width
  }

  SunshineSection {
    width: parent.width
    store: root.store
  }

  Item {
    visible: root.status.firewall
    width: parent.width
    height: Math.max(firewallText.implicitHeight, firewallButton.implicitHeight)

    Text {
      id: firewallText
      anchors.left: parent.left
      anchors.right: firewallButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      text: "Your firewall is on. The TV needs to reach this PC on your home network."
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Button {
      id: firewallButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      iconText: ""
      text: "Allow on home network"
      fontSize: Style.font.caption
      bordered: true
      onClicked: root.store.send(["firewall"])
    }
  }
}
