import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

Column {
  id: root

  property var accounts: []
  property string activeAccountId: ""
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family
  property bool adding: false
  property string renamingId: ""
  property string renamingLabel: ""

  readonly property color dimmed: Qt.darker(foreground, 1.5)
  readonly property bool typing: labelField.activeFocus || renameField.activeFocus

  signal switchRequested(string accountId)
  signal addRequested(string label)
  signal renameRequested(string accountId, string label)
  signal moveRequested(string accountId, string direction)
  signal addCancelled()

  function startAdding() {
    renamingId = ""
    adding = true
    Qt.callLater(function() {
      labelField.text = ""
      labelField.forceActiveFocus()
    })
  }

  function stopAdding() {
    adding = false
    addCancelled()
  }

  function startRenaming(accountId, label) {
    adding = false
    renamingId = accountId
    renamingLabel = label
    Qt.callLater(function() {
      renameField.text = label
      renameField.selectAll()
      renameField.forceActiveFocus()
    })
  }

  function stopRenaming() {
    renamingId = ""
    addCancelled()
  }

  function startRenamingActive() {
    for (var i = 0; i < accounts.length; i++)
      if (accounts[i].accountId === activeAccountId) startRenaming(activeAccountId, accounts[i].accountLabel || "")
  }

  spacing: Style.space(8)

  PanelSectionHeader {
    text: "ACCOUNTS"
    foreground: root.foreground
    fontFamily: root.fontFamily
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.accounts

      Rectangle {
        id: accountChip

        required property var modelData
        required property int index

        readonly property bool isActive: modelData.accountId === root.activeAccountId
        readonly property bool showArrows: chipHover.hovered && root.accounts.length > 1
        readonly property real sessionUsed: Model.sessionPercent(modelData)

        width: Math.max(Style.space(120), chipColumn.implicitWidth + Style.space(24))
        height: chipColumn.implicitHeight + Style.space(16)
        radius: Style.cornerRadius
        color: isActive
          ? Style.selectedFillFor(root.foreground, Colors.accent)
          : (chipMouse.containsMouse ? Style.hoverFillFor(root.foreground, Colors.accent) : "transparent")
        border.width: 1
        border.color: isActive
          ? Colors.accent
          : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.15)

        Column {
          id: chipColumn
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: Style.space(12)
          anchors.rightMargin: Style.space(12)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(4)

          Row {
            spacing: Style.space(6)

            Text {
              visible: accountChip.isActive
              textFormat: Text.PlainText
              text: "󰄬"
              color: Colors.accent
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }

            Text {
              textFormat: Text.PlainText
              text: accountChip.modelData.accountLabel || "Account"
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }

            Text {
              visible: text !== ""
              textFormat: Text.PlainText
              text: Model.planLabel(accountChip.modelData)
              color: root.dimmed
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Rectangle {
            visible: accountChip.sessionUsed >= 0
            width: parent.width
            height: Style.space(3)
            radius: height / 2
            color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.12)

            Rectangle {
              width: parent.width * Model.clamp(accountChip.sessionUsed, 0, 1)
              height: parent.height
              radius: parent.radius
              color: accountChip.sessionUsed >= 0.9 ? Colors.urgent : root.foreground
            }
          }

          Text {
            visible: accountChip.modelData.signedIn === false
            textFormat: Text.PlainText
            text: "Not signed in"
            color: Colors.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        HoverHandler {
          id: chipHover
        }

        MouseArea {
          id: chipMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton)
              root.startRenaming(accountChip.modelData.accountId, accountChip.modelData.accountLabel || "")
            else
              root.switchRequested(accountChip.modelData.accountId)
          }
          onDoubleClicked: root.startRenaming(accountChip.modelData.accountId, accountChip.modelData.accountLabel || "")
        }

        Row {
          anchors.top: parent.top
          anchors.right: parent.right
          anchors.topMargin: Style.space(2)
          anchors.rightMargin: Style.space(4)
          spacing: Style.space(2)
          visible: accountChip.showArrows

          Repeater {
            model: [
              { glyph: "‹", direction: "up", allowed: accountChip.index > 0, tip: "Move left" },
              { glyph: "›", direction: "down", allowed: accountChip.index < root.accounts.length - 1, tip: "Move right" }
            ]

            Text {
              id: arrow

              required property var modelData

              visible: modelData.allowed
              textFormat: Text.PlainText
              text: modelData.glyph
              color: arrowMouse.containsMouse ? Colors.accent : root.dimmed
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              font.bold: true

              MouseArea {
                id: arrowMouse
                anchors.fill: parent
                anchors.margins: -Style.space(3)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.moveRequested(accountChip.modelData.accountId, arrow.modelData.direction)
              }
            }
          }
        }

        PanelToolTip {
          visible: chipMouse.containsMouse
          text: (accountChip.isActive
            ? "In use: " + Model.accountSubtitle(accountChip.modelData)
            : "Switch to " + (accountChip.modelData.accountLabel || "this account"))
            + "\nRight-click to rename"
          fontFamily: root.fontFamily
        }
      }
    }

    Rectangle {
      visible: !root.adding
      width: addRow.implicitWidth + Style.space(24)
      height: Style.space(40)
      radius: Style.cornerRadius
      color: addMouse.containsMouse ? Style.hoverFillFor(root.foreground, Colors.accent) : "transparent"
      border.width: 1
      border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.15)

      Row {
        id: addRow
        anchors.centerIn: parent
        spacing: Style.space(6)

        Text {
          textFormat: Text.PlainText
          text: "+"
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "Add account"
          color: root.dimmed
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }
      }

      MouseArea {
        id: addMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.startAdding()
      }
    }
  }

  TextField {
    id: renameField
    visible: root.renamingId !== ""
    width: parent.width
    placeholderText: "New name for " + root.renamingLabel + ", Enter to save"
    foreground: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall

    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) {
        root.stopRenaming()
        event.accepted = true
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        if (renameField.text.trim() !== "") root.renameRequested(root.renamingId, renameField.text.trim())
        root.stopRenaming()
        event.accepted = true
      }
    }
  }

  TextField {
    id: labelField
    visible: root.adding
    width: parent.width
    placeholderText: "Name this account (Work, Personal...) and press Enter to sign in"
    foreground: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall

    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) {
        root.stopAdding()
        event.accepted = true
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        if (labelField.text.trim() !== "") root.addRequested(labelField.text.trim())
        root.stopAdding()
        event.accepted = true
      }
    }
  }
}
