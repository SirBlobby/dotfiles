import QtQuick
import qs.Commons

Row {
  id: root

  property var outputs: []
  property string selectedName: ""
  property string globalPath: ""
  property var assignments: ({})

  signal picked(string name)

  readonly property var entries: [""].concat(outputs)
  readonly property real tileWidth: Style.spaceReal(132)

  spacing: Style.spaceReal(8)

  Repeater {
    model: root.entries

    Rectangle {
      id: tile

      required property string modelData

      readonly property bool selected: root.selectedName === modelData
      readonly property bool hasOwn: modelData !== "" && !!root.assignments[modelData]
      readonly property string shownPath: modelData === "" ? root.globalPath : (root.assignments[modelData] || root.globalPath)

      width: root.tileWidth
      height: preview.height + label.implicitHeight + Style.spaceReal(14)
      radius: Style.cornerRadius
      color: Util.alpha(selected ? Colors.blue : Colors.foreground, selected ? 0.14 : (tileHover.hovered ? 0.08 : 0.04))
      border.width: 1
      border.color: selected ? Colors.blue : Util.alpha(Colors.foreground, 0.15)

      Rectangle {
        id: preview
        anchors.top: parent.top
        anchors.topMargin: Style.spaceReal(6)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - Style.spaceReal(12)
        height: width * 9 / 16
        radius: Style.cornerRadius
        color: Util.alpha(Colors.background, 0.6)
        clip: true

        Image {
          anchors.fill: parent
          source: tile.shownPath ? Util.fileUrl(tile.shownPath) : ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          sourceSize.width: Math.round(parent.width * 2)
          opacity: tile.modelData === "" || tile.hasOwn ? 1 : 0.45
        }

        Text {
          visible: tile.modelData === ""
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: ""
          color: Colors.foreground
          style: Text.Outline
          styleColor: Util.alpha(Colors.background, 0.8)
          font.family: Style.font.family
          font.pixelSize: Style.font.title
        }
      }

      Text {
        id: label
        anchors.top: preview.bottom
        anchors.topMargin: Style.spaceReal(4)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - Style.spaceReal(12)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: tile.modelData === "" ? "All screens" : tile.modelData + (tile.hasOwn ? "" : "  ·  follows all")
        color: tile.selected ? Colors.blue : Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: tile.selected
      }

      HoverHandler {
        id: tileHover
        cursorShape: Qt.PointingHandCursor
      }

      TapHandler {
        onTapped: root.picked(tile.modelData)
      }
    }
  }
}
