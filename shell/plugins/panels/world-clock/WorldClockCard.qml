import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

Card {
  id: root

  property var shellConfig: null
  property int maximumCities: 5

  readonly property var shownCities: store.cityViews.slice(0, maximumCities)
  readonly property int hiddenCount: Math.max(0, store.cityViews.length - maximumCities)

  signal openRequested()

  implicitWidth: Style.spaceReal(300)

  property bool opened: false

  onOpenedChanged: if (opened) store.refresh()
  border.color: cardHover.hovered ? Colors.accent : borderColor

  WorldClockStore {
    id: store
    legacySettings: Model.legacyEntry(root.shellConfig)
  }

  HoverHandler {
    id: cardHover
    cursorShape: Qt.PointingHandCursor
  }

  TapHandler {
    onTapped: root.openRequested()
  }

  CardHeader {
    icon: "󰇧"
    title: "Clock"
  }

  Text {
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: store.homeCity ? store.homeTime + "  ·  " + store.homeCity.name : "Tap to set where you are"
    color: Colors.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    font.bold: !!store.homeCity
  }

  SunStrip {
    width: parent.width
    city: store.homeCity
    nowMs: store.now.getTime()
    offsetSeconds: store.homeOffsetSeconds
    use24Hour: store.use24Hour
  }

  Repeater {
    model: root.shownCities

    Item {
      id: cityLine

      required property var modelData

      visible: !modelData.home
      width: parent.width
      height: visible ? Math.max(cityName.implicitHeight, cityTime.implicitHeight) : 0

      Rectangle {
        id: statusDot
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Style.spaceReal(7)
        height: width
        radius: width / 2
        color: store.statusColor(cityLine.modelData.status)
      }

      Text {
        id: cityName
        anchors.left: statusDot.right
        anchors.leftMargin: Style.spaceReal(8)
        anchors.right: cityTime.left
        anchors.rightMargin: Style.spaceReal(8)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: cityLine.modelData.name
        color: Util.alpha(Colors.foreground, 0.85)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        id: cityTime
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: cityLine.modelData.time + (cityLine.modelData.offset !== "" && cityLine.modelData.offset !== "Same time" ? "  " + cityLine.modelData.offset : "")
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  Text {
    visible: store.cityViews.length === 0 || root.hiddenCount > 0
    width: parent.width
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: store.cityViews.length === 0 ? "No cities yet" : "+" + root.hiddenCount + " more"
    color: Util.alpha(Colors.foreground, 0.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
