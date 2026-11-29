import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var results: []
  property int selectedIndex: 0
  property bool searching: false
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property bool typing: searchField.activeFocus
  readonly property string query: searchField.text.trim()

  signal searchRequested(string text)
  signal placePicked(var place)
  signal dismissed()

  function focusField() {
    searchField.selectAll()
    searchField.forceActiveFocus()
  }

  function clear() {
    searchField.text = ""
  }

  function moveSelection(step) {
    if (results.length === 0) return
    selectedIndex = Math.max(0, Math.min(results.length - 1, selectedIndex + step))
  }

  onResultsChanged: selectedIndex = 0

  spacing: Style.space(4)

  TextField {
    id: searchField
    width: parent.width
    placeholderText: "󰍉  Search for a place to add"
    foreground: root.foreground
    font.family: root.fontFamily

    onTextChanged: root.searchRequested(text.trim())

    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) {
        root.clear()
        root.dismissed()
        event.accepted = true
      } else if (event.key === Qt.Key_Down) {
        root.moveSelection(1)
        event.accepted = true
      } else if (event.key === Qt.Key_Up) {
        root.moveSelection(-1)
        event.accepted = true
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        if (root.results.length > 0) root.placePicked(root.results[root.selectedIndex])
        event.accepted = true
      }
    }
  }

  Text {
    visible: root.searching && root.results.length === 0 && root.query.length >= 2
    text: "Searching..."
    color: Qt.darker(root.foreground, 1.5)
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    font.italic: true
  }

  Repeater {
    model: root.query.length >= 2 ? root.results : []

    Rectangle {
      required property var modelData
      required property int index

      width: root.width
      height: resultRow.implicitHeight + Style.space(10)
      radius: Style.cornerRadius
      color: index === root.selectedIndex ? Style.hoverFillFor(root.foreground, Colors.accent) : "transparent"

      Row {
        id: resultRow
        anchors.left: parent.left
        anchors.leftMargin: Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(8)

        Text {
          textFormat: Text.PlainText
          text: modelData.name
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
        }

        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.region
          color: Qt.darker(root.foreground, 1.5)
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: root.selectedIndex = index
        onClicked: root.placePicked(modelData)
      }
    }
  }
}
