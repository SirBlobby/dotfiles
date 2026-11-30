import QtQuick
import qs.Commons
import "Model.js" as Model
import "SunTimes.js" as SunTimes

Column {
  id: root

  property var city: null
  property double nowMs: Date.now()
  property int offsetSeconds: 0
  property bool use24Hour: false
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.bodySmall

  readonly property var events: city ? SunTimes.sunEvents(nowMs, city.latitude, city.longitude, offsetSeconds) : null
  readonly property var fractions: events ? SunTimes.dayFraction(events, nowMs, offsetSeconds) : null
  readonly property bool daytime: events !== null && (events.polar === "day" || (events.sunrise !== null && nowMs >= events.sunrise && nowMs < events.sunset))
  readonly property color dimmed: Qt.darker(foreground, 1.5)

  function timeText(ms) {
    return ms === null ? "--" : Model.formatClock(Model.cityClock(ms, root.offsetSeconds), root.use24Hour)
  }

  visible: city !== null
  spacing: Style.space(5)

  Item {
    width: parent.width
    height: riseText.implicitHeight

    Text {
      id: riseText
      anchors.left: parent.left
      textFormat: Text.PlainText
      text: "󰖜 " + root.timeText(root.events ? root.events.sunrise : null)
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: root.fontSize
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: root.events ? SunTimes.summary(root.events, root.nowMs) : ""
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: root.timeText(root.events ? root.events.sunset : null) + " 󰖛"
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: root.fontSize
    }
  }

  Item {
    width: parent.width
    height: Style.space(8)

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: Style.space(3)
      radius: height / 2
      color: Util.alpha(root.foreground, 0.1)
    }

    Rectangle {
      visible: root.fractions !== null
      anchors.verticalCenter: parent.verticalCenter
      x: root.fractions ? parent.width * Math.max(0, root.fractions.rise) : 0
      width: root.fractions ? parent.width * Math.max(0, Math.min(1, root.fractions.set) - Math.max(0, root.fractions.rise)) : 0
      height: Style.space(3)
      radius: height / 2
      color: Util.alpha(Colors.magenta, 0.6)
    }

    Rectangle {
      visible: root.fractions !== null
      anchors.verticalCenter: parent.verticalCenter
      x: root.fractions ? parent.width * Math.max(0, Math.min(1, root.fractions.now)) - width / 2 : 0
      width: Style.space(8)
      height: width
      radius: width / 2
      color: root.daytime ? Colors.magenta : root.foreground
      border.width: 1
      border.color: Colors.background
    }
  }
}
