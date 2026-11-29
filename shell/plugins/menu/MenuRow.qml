import QtQuick
import qs.Commons
import qs.Ui

BorderSurface {
  id: row

  required property int index
  required property string itemId
  required property string kind
  required property string icon
  required property string iconFont
  required property string appIcon
  required property string appId
  required property string label
  required property string target
  required property string detail
  required property string swatches
  required property string path
  required property string action
  required property int childCount
  required property string shortcut
  required property string badge
  required property bool checked

  property var menu: null

  readonly property bool hasCursor: menu.cursorActive && row.index === menu.selectedIndex
  readonly property bool isApp: row.kind === "app"
  readonly property bool isMenu: row.kind === "menu" || row.kind === "link"
  readonly property bool hasIcon: row.icon.length > 0 || row.isApp
  readonly property bool showsDetail: menu.dmenuActive && row.detail.length > 0
  readonly property color textColor: row.hasCursor ? menu.selectedText : menu.foreground
  readonly property real iconSlot: menu.dmenuActive ? Style.space(36) : Style.space(30)
  readonly property var shortcutKeys: row.shortcut.length > 0 ? row.shortcut.split(" ") : []

  width: ListView.view.width
  height: menu.rowHeightForDetail(row.detail)
  radius: menu.cornerRadius
  color: row.hasCursor ? menu.selectedBackground : "transparent"
  borderSpec: row.hasCursor ? menu.selectedBorderSpec : Border.none()

  Text {
    id: iconText
    textFormat: Text.PlainText
    visible: row.hasIcon && !row.isApp
    text: row.icon
    color: menu.dmenuActive ? row.textColor : menu.tint
    opacity: menu.dmenuActive || row.hasCursor ? 1 : 0.8
    font.family: row.iconFont.length > 0 ? row.iconFont : menu.fontFamily
    font.pixelSize: menu.dmenuActive ? Style.font.iconLarge : Style.font.title
    width: row.iconSlot
    elide: Text.ElideRight
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    anchors.left: parent.left
    anchors.leftMargin: menu.rowReservedBorderLeft + Style.space(8)
    y: contentColumn.y + labelText.y + (labelText.height - height) / 2
  }

  Image {
    visible: row.isApp
    width: menu.dmenuActive ? Style.font.iconLarge : Style.font.heading + Style.space(4)
    height: width
    fillMode: Image.PreserveAspectFit
    sourceSize.width: width * Screen.devicePixelRatio
    sourceSize.height: height * Screen.devicePixelRatio
    source: row.isApp && menu.appLibrary ? menu.appLibrary.iconSource(row.appIcon) : ""
    asynchronous: true
    anchors.left: parent.left
    anchors.leftMargin: menu.rowReservedBorderLeft + Style.space(8) + (row.iconSlot - width) / 2
    y: contentColumn.y + labelText.y + (labelText.height - height) / 2
  }

  Column {
    id: contentColumn
    anchors.left: row.hasIcon ? iconText.right : parent.left
    anchors.leftMargin: row.hasIcon ? Style.space(6) : menu.rowReservedBorderLeft + Style.space(18)
    anchors.right: swatchRow.left
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(3)

    Text {
      id: labelText
      textFormat: Text.PlainText
      width: parent.width
      text: row.label
      color: row.textColor
      font.family: menu.fontFamily
      font.pixelSize: Style.font.heading
      font.weight: Font.Medium
      elide: Text.ElideRight
    }

    Text {
      textFormat: Text.PlainText
      width: parent.width
      text: row.detail
      visible: row.showsDetail
      color: menu.foreground
      opacity: 0.52
      font.family: menu.fontFamily
      font.pixelSize: Style.font.bodySmall
      elide: Text.ElideRight
    }
  }

  Row {
    id: swatchRow
    anchors.right: trail.left
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(4)

    Repeater {
      model: row.swatches.split(" ").filter(function(color) { return color.length > 0 })

      Rectangle {
        required property string modelData
        width: Style.space(16)
        height: Style.space(16)
        radius: Style.space(4)
        color: modelData
        border.width: 1
        border.color: Util.alpha(row.textColor, 0.35)
      }
    }
  }

  Row {
    id: trail
    anchors.right: parent.right
    anchors.rightMargin: menu.rowReservedBorderRight + Style.space(8)
    y: contentColumn.y + labelText.y + (labelText.height - height) / 2
    spacing: Style.space(10)

    Row {
      visible: row.shortcutKeys.length > 0
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Repeater {
        model: row.shortcutKeys

        Rectangle {
          required property string modelData

          width: keyText.implicitWidth + Style.space(10)
          height: keyText.implicitHeight + Style.space(4)
          radius: Math.min(4, menu.cornerRadius)
          color: Util.alpha(menu.foreground, 0.08)

          Text {
            id: keyText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: modelData
            color: menu.foreground
            opacity: 0.8
            font.family: menu.fontFamily
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }
    }

    Text {
      visible: row.badge.length > 0 && row.shortcutKeys.length === 0
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: row.badge.toUpperCase()
      color: Qt.darker(menu.foreground, 1.4)
      font.family: menu.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 1.2
    }

    Text {
      visible: row.checked
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "󰄬"
      color: menu.tint
      font.family: menu.fontFamily
      font.pixelSize: Style.font.heading
    }

    Text {
      visible: row.isMenu
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "›"
      color: row.textColor
      opacity: 0.36
      font.family: menu.fontFamily
      font.pixelSize: Style.font.heading
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: menu.selectFromPointer(row.index, row, { x: mouseArea.mouseX, y: mouseArea.mouseY })
    onPositionChanged: function(mouse) { menu.selectFromPointer(row.index, row, mouse) }
    onClicked: {
      menu.cursorActive = true
      menu.selectedIndex = row.index
      menu.activateIndex(row.index, true)
    }
  }
}
