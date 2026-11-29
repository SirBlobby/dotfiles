import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "SshModel.js" as SshModel

Card {
  id: root

  property bool opened: false
  property string mode: "ssh"
  property var hostData: ({ ssh: [], netbird: [], recent: [] })
  property int maximumRows: 6

  signal connected()

  readonly property var entries: mode === "ssh" ? SshModel.sshEntries(hostData) : SshModel.netbirdEntries(hostData)
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)

  function refresh() {
    if (!hostsProcess.running) hostsProcess.running = true
  }

  function connectToEntry(entry) {
    if (root.mode === "netbird") root.connectTo(SshModel.netbirdTarget(userField.text || root.hostData.netbirdUser, entry.target))
    else root.connectTo(entry.target)
  }

  function connectTo(target) {
    if (!SshModel.isValidTarget(target)) return
    Quickshell.execDetached(["blob-ssh", "connect", root.mode, target])
    targetField.text = ""
    root.connected()
  }

  implicitWidth: Style.spaceReal(300)

  onOpenedChanged: if (opened) refresh()

  Process {
    id: hostsProcess
    command: ["blob-ssh", "hosts"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.hostData = JSON.parse(String(text || "{}"))
        } catch (error) {
          root.hostData = { ssh: [], netbird: [], recent: [] }
        }
      }
    }
  }

  CardHeader {
    icon: "󰀘"
    title: "SSH"
  }

  Row {
    width: parent.width
    spacing: Style.spaceReal(6)

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "SSH"
      fontSize: Style.font.caption
      bordered: true
      active: root.mode === "ssh"
      onClicked: root.mode = "ssh"
    }

    Button {
      width: (parent.width - parent.spacing) / 2
      text: "NetBird"
      fontSize: Style.font.caption
      bordered: true
      active: root.mode === "netbird"
      onClicked: root.mode = "netbird"
    }
  }

  Row {
    visible: root.mode === "netbird"
    width: parent.width
    spacing: Style.spaceReal(8)

    Text {
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "User"
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    TextField {
      id: userField
      width: parent.width - parent.spacing - Style.spaceReal(32)
      text: root.hostData.netbirdUser || ""
      placeholderText: "username"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }

  TextField {
    id: targetField
    width: parent.width
    placeholderText: root.mode === "ssh" ? "user@host" : "user@100.x.x.x"
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    onAccepted: root.connectTo(text.trim())
  }

  Text {
    visible: root.entries.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.mode === "ssh" ? "No hosts in ~/.ssh/config yet. Type one above." : "No NetBird peers. Connect NetBird first."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.italic: true
  }

  Repeater {
    model: root.entries.slice(0, root.maximumRows)

    Rectangle {
      id: hostRow

      required property var modelData

      width: parent.width
      height: hostColumn.implicitHeight + Style.spaceReal(8)
      radius: Style.cornerRadius
      color: hostMouse.containsMouse ? Util.alpha(Colors.foreground, 0.08) : "transparent"
      opacity: modelData.online ? 1 : 0.5

      Column {
        id: hostColumn
        anchors.left: parent.left
        anchors.right: connectGlyph.left
        anchors.leftMargin: Style.spaceReal(6)
        anchors.rightMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: hostRow.modelData.title
          color: Colors.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }

        Text {
          width: parent.width
          elide: Text.ElideMiddle
          textFormat: Text.PlainText
          text: hostRow.modelData.subtitle
          color: root.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      Text {
        id: connectGlyph
        anchors.right: parent.right
        anchors.rightMargin: Style.spaceReal(6)
        anchors.verticalCenter: parent.verticalCenter
        visible: hostMouse.containsMouse
        textFormat: Text.PlainText
        text: ""
        color: Colors.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      MouseArea {
        id: hostMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton) {
            targetField.text = "@" + hostRow.modelData.target
            targetField.cursorPosition = 0
            targetField.forceActiveFocus()
          } else {
            root.connectToEntry(hostRow.modelData)
          }
        }
      }
    }
  }

  Text {
    visible: root.entries.length > root.maximumRows
    textFormat: Text.PlainText
    text: "+" + (root.entries.length - root.maximumRows) + " more, type to connect"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "Click to connect. Right-click to pick a user."
    color: Qt.darker(Colors.foreground, 2)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }
}
