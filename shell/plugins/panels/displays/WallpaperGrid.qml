import QtQuick
import qs.Commons
import "WallpaperModel.js" as WallpaperModel

Item {
  id: root

  property var wallpapers: []
  property string activePath: ""
  property int cursorIndex: -1

  signal chosen(string path)
  signal hovered(int index)

  readonly property int columnCount: grid.columnCount

  function moveCursor(dx, dy) {
    if (root.wallpapers.length === 0) return
    var start = root.cursorIndex < 0 ? Math.max(0, root.wallpapers.indexOf(root.activePath)) : root.cursorIndex
    var next = start + dx + dy * grid.columnCount
    root.cursorIndex = Math.max(0, Math.min(root.wallpapers.length - 1, next))
    grid.positionViewAtIndex(root.cursorIndex, GridView.Contain)
  }

  function activateCursor() {
    if (root.cursorIndex >= 0 && root.cursorIndex < root.wallpapers.length) root.chosen(root.wallpapers[root.cursorIndex])
  }

  function showActive() {
    var index = root.wallpapers.indexOf(root.activePath)
    if (index >= 0) grid.positionViewAtIndex(index, GridView.Center)
  }

  onWallpapersChanged: if (cursorIndex >= wallpapers.length) cursorIndex = wallpapers.length - 1

  GridView {
    id: grid
    anchors.fill: parent
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    readonly property int columnCount: Math.max(1, Math.floor(width / Style.spaceReal(200)))
    cellWidth: width / columnCount
    cellHeight: cellWidth * 9 / 16 + Style.spaceReal(26)
    model: root.wallpapers

    delegate: Item {
      id: cell

      required property var modelData
      required property int index

      readonly property bool active: modelData === root.activePath
      readonly property bool highlighted: hover.hovered || root.cursorIndex === index

      width: grid.cellWidth
      height: grid.cellHeight

      Rectangle {
        id: frame
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Style.spaceReal(5)
        height: width * 9 / 16
        radius: Style.cornerRadius
        color: Util.alpha(Colors.background, 0.6)
        border.width: cell.active || cell.highlighted ? 2 : 1
        border.color: cell.active ? Colors.accent : (cell.highlighted ? Colors.blue : Util.alpha(Colors.foreground, 0.12))
        clip: true

        Image {
          anchors.fill: parent
          anchors.margins: parent.border.width
          source: Util.fileUrl(cell.modelData)
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          sourceSize.width: Math.round(grid.cellWidth * 1.4)
          scale: cell.highlighted ? 1.04 : 1

          Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        Rectangle {
          visible: cell.active
          anchors.top: parent.top
          anchors.right: parent.right
          anchors.margins: Style.spaceReal(6)
          width: activeText.implicitWidth + Style.spaceReal(10)
          height: activeText.implicitHeight + Style.spaceReal(4)
          radius: Style.cornerRadius
          color: Colors.accent

          Text {
            id: activeText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: "  In use"
            color: Colors.background
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }

      Text {
        anchors.top: frame.bottom
        anchors.topMargin: Style.spaceReal(3)
        anchors.left: frame.left
        anchors.right: frame.right
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: WallpaperModel.displayName(cell.modelData)
        color: cell.active ? Colors.accent : (cell.highlighted ? Colors.foreground : Qt.darker(Colors.foreground, 1.4))
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: cell.active
      }

      HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: if (hovered) root.hovered(cell.index)
      }

      TapHandler {
        onTapped: root.chosen(String(cell.modelData))
      }
    }
  }

  Text {
    anchors.centerIn: parent
    visible: root.wallpapers.length === 0
    textFormat: Text.PlainText
    text: "No wallpapers match"
    color: Util.alpha(Colors.foreground, 0.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
