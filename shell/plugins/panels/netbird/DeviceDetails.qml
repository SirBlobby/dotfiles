import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "NetBirdModel.js" as NetBirdModel

Column {
  id: root

  property var store: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property var status: store ? store.status : ({})
  property alias profiles: profileSwitcher

  signal profileEditingFinished()
  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property var rows: [
    { label: "NetBird IP", value: status.netbirdIp || "--", copy: status.netbirdIp || "" },
    { label: "Name", value: status.fqdn || "--", copy: status.fqdn || "" },
    { label: "Management", value: store ? (store.managementHost || "--") : "--", copy: "" },
    { label: "Relays", value: NetBirdModel.relaySummary(status) || "--", copy: "" },
    { label: "Version", value: status.daemonVersion || status.cliVersion || "--", copy: "" }
  ]

  spacing: Style.space(8)

  ProfileSwitcher {
    id: profileSwitcher
    width: parent.width
    store: root.store
    foreground: root.foreground
    fontFamily: root.fontFamily
    onEditingFinished: root.profileEditingFinished()
  }

  PanelSectionHeader {
    topPadding: Style.space(10)
    text: "THIS DEVICE"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  GridLayout {
    width: parent.width
    columns: 2
    columnSpacing: Style.space(16)
    rowSpacing: Style.space(6)

    Repeater {
      model: root.rows

      Item {
        id: detailCell

        required property var modelData

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: cellColumn.implicitHeight

        Column {
          id: cellColumn
          width: parent.width
          spacing: Style.space(1)

          Text {
            textFormat: Text.PlainText
            text: detailCell.modelData.label
            color: root.dimmed
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }

          Text {
            width: parent.width
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            text: cellMouse.containsMouse && detailCell.modelData.copy ? "Copy" : detailCell.modelData.value
            color: cellMouse.containsMouse && detailCell.modelData.copy ? Colors.accent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
        }

        MouseArea {
          id: cellMouse
          anchors.fill: parent
          enabled: detailCell.modelData.copy !== ""
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.store.copy(detailCell.modelData.copy)
        }
      }
    }
  }

  PanelSectionHeader {
    visible: root.store && root.store.networks.length > 0
    topPadding: Style.space(6)
    text: "NETWORKS"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Text {
    visible: root.store && root.store.networks.length > 0
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store ? root.store.networks.join("   ") : ""
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }

  PanelSectionHeader {
    visible: root.store && root.store.events.length > 0
    topPadding: Style.space(6)
    text: "RECENT EVENTS"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Repeater {
    model: root.store ? root.store.events : []

    Text {
      required property var modelData

      width: root.width
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: modelData.message
      color: modelData.severity === "ERROR" || modelData.severity === "CRITICAL" ? Colors.urgent : root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
