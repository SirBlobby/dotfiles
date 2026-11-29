import QtQuick
import qs.Commons

Item {
  id: root

  required property string section

  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property real dividerHeight: Style.space(17)
  property real headerHeight: Style.space(28)

  readonly property bool isDivider: section === "divider" || section === "drilldown"

  width: ListView.view.width
  height: !section ? 0 : (isDivider ? dividerHeight : headerHeight)
  visible: height > 0

  Rectangle {
    visible: root.isDivider
    anchors.left: parent.left
    anchors.leftMargin: Style.space(4)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(4)
    anchors.verticalCenter: parent.verticalCenter
    height: Style.spacing.hairline
    color: Util.alpha(root.foreground, 0.14)
  }

  Text {
    id: headerText
    visible: !root.isDivider
    anchors.left: parent.left
    anchors.leftMargin: Style.space(10)
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(6)
    textFormat: Text.PlainText
    text: root.section.toUpperCase()
    color: Qt.darker(root.foreground, 1.4)
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Rectangle {
    visible: !root.isDivider
    anchors.left: headerText.right
    anchors.leftMargin: Style.space(10)
    anchors.right: parent.right
    anchors.rightMargin: Style.space(4)
    anchors.verticalCenter: headerText.verticalCenter
    height: Style.spacing.hairline
    color: Util.alpha(root.foreground, 0.1)
  }
}
