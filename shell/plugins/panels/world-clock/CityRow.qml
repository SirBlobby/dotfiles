import QtQuick
import qs.Commons
import qs.Ui

Rectangle {
  id: root

  property var city: ({ id: "", name: "", region: "", people: [], home: false, time: "", hour: -1, day: "", offset: "", temperature: "", advice: "", status: "" })
  property bool selected: false
  property bool editingPeople: false
  property var statusColors: ({})
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property color statusColor: statusColors[city.status] || Colors.muted

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property bool showActions: hover.hovered || selected
  readonly property string detailText: [city.day, city.offset, city.temperature].filter(function(part) { return part !== "" }).join("  ·  ")

  signal homeRequested(string cityId)
  signal removeRequested(string cityId)
  signal peopleEditRequested(string cityId)
  signal peopleCommitted(string cityId, string peopleText)
  signal peopleEditCancelled()

  component RowAction: Text {
    id: action

    property string tooltip: ""
    property color idleColor: Colors.foreground
    property color hoverColor: Colors.accent
    signal activated()

    font.pixelSize: Style.font.body
    color: actionMouse.containsMouse ? hoverColor : idleColor

    MouseArea {
      id: actionMouse
      anchors.fill: parent
      anchors.margins: -Style.space(5)
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: action.activated()

      PanelToolTip {
        visible: actionMouse.containsMouse
        text: action.tooltip
        fontFamily: action.font.family
      }
    }
  }

  component PersonChip: Rectangle {
    id: chip

    property string name: ""
    property color foreground: Colors.foreground
    property string fontFamily: Style.font.family

    implicitWidth: chipText.implicitWidth + Style.space(14)
    implicitHeight: chipText.implicitHeight + Style.space(4)
    radius: height / 2
    color: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.08)

    Text {
      id: chipText
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: chip.name
      color: chip.foreground
      font.family: chip.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  onEditingPeopleChanged: {
    if (!editingPeople) return
    Qt.callLater(function() {
      peopleField.text = root.city.people.join(", ")
      peopleField.selectAll()
      peopleField.forceActiveFocus()
    })
  }

  width: parent ? parent.width : 0
  height: content.implicitHeight + Style.space(24)
  radius: Style.cornerRadius
  color: selected || hover.hovered
    ? Style.hoverFillFor(foreground, Colors.accent)
    : Qt.rgba(foreground.r, foreground.g, foreground.b, 0.03)
  border.width: 1
  border.color: city.home
    ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.5)
    : Qt.rgba(foreground.r, foreground.g, foreground.b, 0.06)

  HoverHandler {
    id: hover
  }

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(16)
    anchors.rightMargin: Style.space(16)
    spacing: Style.space(8)

    Item {
      width: parent.width
      height: Math.max(titleRow.implicitHeight, timeText.implicitHeight)

      Row {
        id: titleRow
        anchors.left: parent.left
        anchors.right: actions.left
        anchors.rightMargin: Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(10)
        clip: true

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(10)
          height: width
          radius: width / 2
          color: root.statusColor
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.city.name
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.city.region
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        Text {
          visible: root.city.home
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "HOME"
          color: Colors.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 1
        }
      }

      Row {
        id: actions
        anchors.right: timeText.left
        anchors.rightMargin: Style.space(18)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(14)
        opacity: root.showActions ? 1 : 0
        enabled: root.showActions

        RowAction {
          visible: !root.city.home
          text: "󰋜"
          tooltip: "I am here"
          font.family: root.fontFamily
          idleColor: root.dimmed
          hoverColor: Style.hoverStateColor(root.foreground, Colors.accent)
          onActivated: root.homeRequested(root.city.id)
        }

        RowAction {
          text: "󰀄"
          tooltip: "Name the people here"
          font.family: root.fontFamily
          idleColor: root.dimmed
          hoverColor: Style.hoverStateColor(root.foreground, Colors.accent)
          onActivated: root.peopleEditRequested(root.city.id)
        }

        RowAction {
          text: "✕"
          tooltip: "Remove"
          font.family: root.fontFamily
          idleColor: root.dimmed
          hoverColor: Colors.urgent
          onActivated: root.removeRequested(root.city.id)
        }
      }

      Text {
        id: timeText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.city.time
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
        font.bold: true
      }
    }

    Item {
      width: parent.width
      height: Math.max(adviceRow.implicitHeight, detailsText.implicitHeight)

      Row {
        id: adviceRow
        anchors.left: parent.left
        anchors.right: detailsText.left
        anchors.rightMargin: Style.space(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(6)
        clip: true

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.city.advice
          color: root.statusColor
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          rightPadding: Style.space(6)
        }

        Repeater {
          model: root.editingPeople ? [] : root.city.people

          PersonChip {
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            name: modelData
            foreground: root.foreground
            fontFamily: root.fontFamily
          }
        }

        Text {
          visible: !root.editingPeople && root.city.people.length === 0 && root.showActions
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "No one here yet"
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.italic: true
        }
      }

      Text {
        id: detailsText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.detailText
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
      }
    }

    TextField {
      id: peopleField
      visible: root.editingPeople
      width: parent.width
      placeholderText: "Who lives here? Names, separated by commas"
      foreground: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall

      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          root.peopleEditCancelled()
          event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.peopleCommitted(root.city.id, peopleField.text)
          event.accepted = true
        }
      }
    }

    CallWindowStrip {
      width: parent.width
      currentHour: root.city.hour
      foreground: root.foreground
      statusColors: root.statusColors
    }
  }
}
