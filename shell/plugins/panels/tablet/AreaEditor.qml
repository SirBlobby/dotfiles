import QtQuick
import qs.Commons

Item {
  id: root

  property real tabletWidth: 152.4
  property real tabletHeight: 101.6
  property var area: ({ x: 0, y: 0, width: 152.4, height: 101.6 })
  property real screenRatio: 16 / 9
  property bool keepRatio: false

  signal areaChosen(real x, real y, real width, real height)

  readonly property real scale: width / tabletWidth
  readonly property real minimumSize: 20

  function clampArea(x, y, width, height) {
    width = Math.max(root.minimumSize, Math.min(root.tabletWidth, width))
    height = Math.max(root.minimumSize, Math.min(root.tabletHeight, height))
    x = Math.max(0, Math.min(root.tabletWidth - width, x))
    y = Math.max(0, Math.min(root.tabletHeight - height, y))
    return { x: x, y: y, width: width, height: height }
  }

  property var draft: area

  onAreaChanged: if (!moveDrag.active && !resizeDrag.active) draft = area

  height: width * tabletHeight / tabletWidth

  Rectangle {
    anchors.fill: parent
    radius: Style.cardRadius
    color: Util.alpha(Colors.foreground, 0.04)
    border.width: 1
    border.color: Util.alpha(Colors.foreground, 0.25)
  }

  Rectangle {
    id: areaBox
    x: root.draft.x * root.scale
    y: root.draft.y * root.scale
    width: root.draft.width * root.scale
    height: root.draft.height * root.scale
    color: Util.alpha(Colors.blue, moveDrag.active || resizeDrag.active ? 0.3 : 0.18)
    border.width: 2
    border.color: Colors.blue
    radius: Style.cornerRadius

    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: root.draft.width.toFixed(0) + " × " + root.draft.height.toFixed(0) + " mm"
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    DragHandler {
      id: moveDrag
      target: null
      cursorShape: Qt.SizeAllCursor
      property var start: null
      onActiveChanged: {
        if (active) start = root.draft
        else root.areaChosen(root.draft.x, root.draft.y, root.draft.width, root.draft.height)
      }
      onTranslationChanged: if (active && start) {
        root.draft = root.clampArea(start.x + translation.x / root.scale, start.y + translation.y / root.scale, start.width, start.height)
      }
    }

    Rectangle {
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: -width / 2
      width: Style.space(14)
      height: width
      radius: width / 2
      color: Colors.blue
      border.width: 2
      border.color: Colors.background

      DragHandler {
        id: resizeDrag
        target: null
        cursorShape: Qt.SizeFDiagCursor
        property var start: null
        onActiveChanged: {
          if (active) start = root.draft
          else root.areaChosen(root.draft.x, root.draft.y, root.draft.width, root.draft.height)
        }
        onTranslationChanged: if (active && start) {
          var width = start.width + translation.x / root.scale
          var height = root.keepRatio ? width / root.screenRatio : start.height + translation.y / root.scale
          if (root.keepRatio && start.y + height > root.tabletHeight) {
            height = root.tabletHeight - start.y
            width = height * root.screenRatio
          }
          root.draft = root.clampArea(start.x, start.y, width, height)
        }
      }
    }
  }
}
