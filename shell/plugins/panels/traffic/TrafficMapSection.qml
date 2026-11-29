import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null
  property var markers: []
  property var home: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property string statusText: {
    if (!store) return ""
    if (store.geoAvailable) return store.placeSummary.places + " places  ·  " + store.placeSummary.countries + " countries"
    if (store.geoDownloading) return "Downloading the location database…"
    if (store.geoDownloadFailed) return "Location database download failed. Run blob-traffic geo-update"
    return "Install python-maxminddb for the map"
  }

  spacing: Style.space(10)

  Item {
    width: parent.width
    height: mapHeader.implicitHeight

    PanelSectionHeader {
      id: mapHeader
      anchors.left: parent.left
      text: "WHERE YOUR APPS CONNECT"
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: mapHeader.verticalCenter
      textFormat: Text.PlainText
      text: root.statusText
      color: root.store && root.store.geoDownloadFailed ? Colors.urgent : root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  WorldMap {
    width: parent.width
    height: implicitHeight
    markers: root.markers
    home: root.home
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Item {
    width: parent.width
    height: attribution.implicitHeight

    Text {
      anchors.left: parent.left
      textFormat: Text.PlainText
      text: root.home ? "●  " + root.home.name : "Set a home city in Clock to draw lines from you"
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      id: attribution
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: "IP geolocation by DB-IP"
      color: Qt.darker(root.foreground, 2)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
