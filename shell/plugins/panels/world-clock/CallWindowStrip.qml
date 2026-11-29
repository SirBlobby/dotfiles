import QtQuick
import qs.Commons
import "Model.js" as Model

Item {
  id: root

  property real currentHour: -1
  property color foreground: Colors.foreground
  property var statusColors: ({})

  readonly property real segmentGap: 1
  readonly property real segmentWidth: (width - segmentGap * 23) / 24

  implicitHeight: Style.space(6)

  Row {
    anchors.fill: parent
    spacing: root.segmentGap

    Repeater {
      model: 24

      Rectangle {
        required property int index

        readonly property string status: Model.callAdvice(index).status

        width: root.segmentWidth
        height: root.height
        radius: Style.cornerRadius > 0 ? Math.min(2, height / 2) : 0
        color: root.statusColors[status] || Colors.muted
        opacity: status === Model.CALL_ASLEEP ? 0.3 : 0.85
      }
    }
  }

  Rectangle {
    visible: root.currentHour >= 0
    x: Math.round(root.currentHour / 24 * root.width - width / 2)
    y: -Style.space(3)
    width: Style.space(3)
    height: root.height + Style.space(6)
    radius: width / 2
    color: root.foreground
  }
}
