import QtQuick
import qs.Commons
import qs.Ui
import "HomelabFormat.js" as HomelabFormat

Column {
  id: root

  property var store: null
  property string service: "plex"

  signal done()

  readonly property var info: HomelabFormat.SERVICE_INFO[service]
  readonly property var saved: store.config[service] || ({ url: "", username: "", hasSecret: false })
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: urlField.activeFocus || userField.activeFocus || secretField.activeFocus

  function save() {
    root.store.saveSetup(root.service, urlField.text.trim(), userField.text.trim(), secretField.text)
    secretField.text = ""
    root.done()
  }

  spacing: Style.space(10)

  onServiceChanged: {
    urlField.text = root.saved.url || ""
    userField.text = root.saved.username || ""
    secretField.text = ""
  }

  Text {
    textFormat: Text.PlainText
    text: (root.info.title + " setup").toUpperCase()
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Text {
    textFormat: Text.PlainText
    text: "Address"
    color: Qt.darker(Colors.foreground, 1.3)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  TextField {
    id: urlField
    width: parent.width
    text: root.saved.url || ""
    placeholderText: "http://192.168.1.214:8080"
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    onAccepted: root.save()
  }

  Text {
    visible: root.info.needsUser
    textFormat: Text.PlainText
    text: "Username"
    color: Qt.darker(Colors.foreground, 1.3)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  TextField {
    id: userField
    visible: root.info.needsUser
    width: parent.width
    text: root.saved.username || ""
    placeholderText: "admin"
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    onAccepted: root.save()
  }

  Text {
    textFormat: Text.PlainText
    text: root.info.secretLabel + (root.saved.hasSecret ? "  ·  saved in your keyring, leave empty to keep it" : "")
    color: Qt.darker(Colors.foreground, 1.3)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  TextField {
    id: secretField
    width: parent.width
    password: true
    placeholderText: root.saved.hasSecret ? "••••••••" : root.info.secretLabel
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    onAccepted: root.save()
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.info.secretHint + " It is stored in the GNOME keyring, not in a file."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      text: "Save"
      iconText: ""
      fontSize: Style.font.bodySmall
      bordered: true
      selected: true
      onClicked: root.save()
    }

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      text: "Cancel"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.done()
    }

    Button {
      width: (parent.width - parent.spacing * 2) / 3
      visible: root.saved.hasSecret
      text: "Forget key"
      iconText: ""
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.store.forget(root.service)
    }
  }
}
