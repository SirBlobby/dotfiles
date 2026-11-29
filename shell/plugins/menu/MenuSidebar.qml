import QtQuick
import qs.Commons
import qs.Ui

Flickable {
  id: root

  property var entries: []
  property string currentId: "root"
  property bool focused: false
  property color foreground: Colors.foreground
  property color tint: Colors.blue
  property string fontFamily: Style.font.family
  property int cornerRadius: Style.cornerRadius
  property real buttonSize: Style.space(36)

  signal entryPicked(string entryId)

  implicitWidth: buttonSize
  implicitHeight: buttonColumn.implicitHeight
  contentWidth: width
  contentHeight: buttonColumn.implicitHeight
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  interactive: contentHeight > height

  Column {
    id: buttonColumn
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.entries

      Item {
        id: sidebarButton

        required property var modelData

        readonly property bool current: modelData.id === root.currentId

        width: buttonColumn.width
        height: root.buttonSize

        Rectangle {
          id: tile
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: root.buttonSize
          height: root.buttonSize
          radius: root.cornerRadius
          color: {
            if (sidebarButton.current) return Util.alpha(root.tint, root.focused ? 0.28 : 0.18)
            if (buttonMouse.containsMouse) return Util.alpha(root.foreground, 0.06)
            return "transparent"
          }
          border.width: sidebarButton.current && root.focused ? 1 : 0
          border.color: root.tint

          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: sidebarButton.modelData.icon
            color: sidebarButton.current ? root.tint : root.foreground
            opacity: sidebarButton.current || buttonMouse.containsMouse ? 1 : 0.55
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
          }
        }

        MouseArea {
          id: buttonMouse
          anchors.fill: tile
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.entryPicked(sidebarButton.modelData.id)
        }

        PanelToolTip {
          visible: buttonMouse.containsMouse
          text: sidebarButton.modelData.label
          fontFamily: root.fontFamily
        }
      }
    }
  }
}
