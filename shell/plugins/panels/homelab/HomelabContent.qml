import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "HomelabFormat.js" as HomelabFormat

Column {
  id: root

  property var store: null
  property bool settingUp: false

  signal closeRequested()

  readonly property string service: store.service
  readonly property var info: HomelabFormat.SERVICE_INFO[service]
  readonly property var status: store.current
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: setupForm.editing || torrentTab.editing
  readonly property bool showSetup: settingUp || (store.loaded && status.configured === false)
  readonly property var tabOptions: [
    { value: "plex", label: "Plex" },
    { value: "immich", label: "Immich" },
    { value: "qbittorrent", label: "qBittorrent" }
  ]

  function headerDetail() {
    if (!root.store.loaded) return "Checking..."
    if (root.status.ok !== true) return root.status.error || "Not set up"
    if (root.service === "plex") return (root.status.name || "Plex") + "  ·  v" + root.status.version
    if (root.service === "immich") return "Immich v" + root.status.version
    return (root.status.connection || "connected") + "  ·  " + (root.status.total || 0) + " torrents"
  }

  onServiceChanged: settingUp = false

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
      color: Util.alpha(root.status.ok ? Colors.blue : Colors.foreground, 0.15)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: root.info.icon
        color: root.status.ok ? Colors.blue : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: buttonRow.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: root.info.title
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.headerDetail().toUpperCase()
        color: root.store.loaded && root.status.ok !== true && root.status.configured !== false ? Colors.urgent : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }

    Row {
      id: buttonRow
      anchors.right: parent.right
      anchors.top: parent.top
      spacing: Style.space(4)

      CardIconButton {
        visible: root.status.ok === true && (root.status.webUrl || "") !== ""
        icon: ""
        onActivated: Quickshell.execDetached(["xdg-open", root.status.webUrl])
      }

      CardIconButton {
        icon: ""
        active: root.settingUp
        onActivated: root.settingUp = !root.settingUp
      }

      CardIconButton {
        icon: ""
        onActivated: root.closeRequested()
      }
    }
  }

  ButtonGroup {
    anchors.horizontalCenter: parent.horizontalCenter
    options: root.tabOptions
    value: root.service
    fontSize: Style.font.bodySmall
    onChanged: function(value) { root.store.service = value }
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

  SetupForm {
    id: setupForm
    visible: root.showSetup
    width: parent.width
    store: root.store
    service: root.service
    onDone: root.settingUp = false
  }

  PlexTab {
    visible: !root.showSetup && root.service === "plex" && root.status.ok === true
    width: parent.width
    status: root.service === "plex" ? root.status : ({})
  }

  ImmichTab {
    visible: !root.showSetup && root.service === "immich" && root.status.ok === true
    width: parent.width
    status: root.service === "immich" ? root.status : ({})
  }

  QbittorrentTab {
    id: torrentTab
    visible: !root.showSetup && root.service === "qbittorrent" && root.status.ok === true
    width: parent.width
    status: root.service === "qbittorrent" ? root.status : ({})
    store: root.store
  }
}
