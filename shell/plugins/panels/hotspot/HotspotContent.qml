import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null
  property bool showPassword: false

  signal closeRequested()
  signal qrRequested(string iface, string ssid)

  readonly property var status: store.status
  readonly property bool isOn: status.state === "on"
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  readonly property bool editing: ssidField.activeFocus || passwordField.activeFocus
  readonly property bool keepMode: status.mode !== "replace"
  readonly property var modeOptions: [
    { value: "keep", label: "Keep Wi-Fi connected" },
    { value: "replace", label: "Use the whole card" }
  ]
  readonly property var bandOptions: [
    { value: "2.4", label: "2.4 GHz" },
    { value: "5", label: "5 GHz" },
    { value: "auto", label: "Auto" }
  ]
  property string band: "2.4"

  function stateText() {
    if (!root.store.loaded) return "Checking..."
    if (!root.status.available) return "No Wi-Fi card"
    if (root.status.state === "starting") return "Starting..."
    if (root.status.state === "stopping") return "Stopping..."
    if (!root.isOn) return root.status.configured ? "Off" : "Not set up yet"
    var count = root.status.clients.length
    return "On  ·  " + count + (count === 1 ? " device" : " devices") + (root.status.upstream ? "  ·  sharing " + root.status.upstream : "")
  }

  function save() {
    root.store.save(ssidField.text.trim(), root.band, passwordField.text)
    passwordField.text = ""
  }

  Connections {
    target: root.store
    function onStatusChanged() {
      if (!ssidField.activeFocus && ssidField.text === "") ssidField.text = root.status.ssid || ""
      if (root.status.configured && root.band !== root.status.band && !bandGroup.touched) root.band = root.status.band
    }
    function onRevealedPasswordChanged() {
      if (root.store.revealedPassword !== "") passwordField.text = root.store.revealedPassword
    }
  }

  spacing: Style.space(14)

  Item {
    width: parent.width
    height: Math.max(heroTile.height, heroText.implicitHeight)

    Rectangle {
      id: heroTile
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(44)
      height: width
      radius: Style.cornerRadius
      color: Util.alpha(root.isOn ? Colors.blue : Colors.foreground, 0.15)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "󰖙"
        color: root.isOn ? Colors.blue : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.display
      }
    }

    Column {
      id: heroText
      anchors.left: heroTile.right
      anchors.leftMargin: Style.space(14)
      anchors.right: hotspotSwitch.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.status.ssid || "Hotspot"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.stateText().toUpperCase()
        color: root.isOn ? Colors.blue : root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }

    ToggleSwitch {
      id: hotspotSwitch
      visible: root.status.configured === true
      anchors.right: closeButton.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      checked: root.isOn || root.status.state === "starting"
      busy: root.store.busy || root.status.state === "starting" || root.status.state === "stopping"
      onToggled: root.store.run([root.isOn ? "off" : "on"])
    }

    CardIconButton {
      id: closeButton
      anchors.right: parent.right
      anchors.top: parent.top
      icon: ""
      onActivated: root.closeRequested()
    }
  }

  Rectangle {
    visible: !root.isOn && root.status.wifiIsUpstream === true
    width: parent.width
    height: warningText.implicitHeight + Style.space(16)
    radius: Style.cornerRadius
    color: Util.alpha(Colors.urgent, 0.1)
    border.width: 1
    border.color: Util.alpha(Colors.urgent, 0.4)

    Text {
      id: warningText
      anchors.centerIn: parent
      width: parent.width - Style.space(20)
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      text: "You are online through Wi-Fi. Starting the hotspot uses the same Wi-Fi card, so it disconnects you and there is no internet to share. Plug in Ethernet or USB tethering first."
      color: Colors.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Column {
    width: parent.width
    spacing: Style.space(6)

    ButtonGroup {
      options: root.modeOptions
      value: root.keepMode ? "keep" : "replace"
      fontSize: Style.font.caption
      onChanged: function(value) {
        if (root.isOn) return
        root.store.status = Object.assign({}, root.store.status, { mode: value, wifiIsUpstream: value === "replace" && root.status.upstream === "" })
        root.store.run(["mode", value])
      }
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      text: root.keepMode
        ? "Like Windows: the hotspot runs on a second, virtual Wi-Fi Direct adapter on 2.4 GHz while you stay connected, and shares your internet through it. Starting it asks for your password."
        : "NetworkManager's own hotspot. It takes over the Wi-Fi card, so use it when you are online over Ethernet or USB tethering."
      color: root.dimmed
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    Text {
      visible: root.keepMode && root.status.helperInstalled === false
      width: parent.width
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
      text: "Run the installer once to add the hotspot helper (it lives in /usr/local/lib/blob, owned by root)."
      color: Colors.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Text {
    visible: root.store.actionMessage !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store.actionMessage
    color: Colors.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Text {
    textFormat: Text.PlainText
    text: "NETWORK NAME"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  TextField {
    id: ssidField
    width: parent.width
    placeholderText: "My hotspot"
    maximumLength: 32
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    onAccepted: root.save()
  }

  Text {
    textFormat: Text.PlainText
    text: "PASSWORD"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    TextField {
      id: passwordField
      width: parent.width - parent.spacing - eyeButton.width
      password: !root.showPassword
      maximumLength: 63
      placeholderText: root.status.configured ? "Leave empty to keep the current password" : "At least 8 characters"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      onAccepted: root.save()
    }

    CardIconButton {
      id: eyeButton
      anchors.verticalCenter: parent.verticalCenter
      icon: root.showPassword ? "" : ""
      onActivated: {
        root.showPassword = !root.showPassword
        if (root.showPassword && passwordField.text === "" && root.status.configured) root.store.revealPassword()
      }
    }
  }

  Item {
    width: parent.width
    height: bandGroup.implicitHeight

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "Band"
      color: Qt.darker(Colors.foreground, 1.3)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }

    ButtonGroup {
      id: bandGroup
      property bool touched: false
      anchors.right: parent.right
      options: root.bandOptions
      value: root.band
      fontSize: Style.font.caption
      onChanged: function(value) {
        touched = true
        root.band = value
      }
    }
  }

  Text {
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "2.4 GHz works everywhere. 5 GHz is faster but your card may not be allowed to broadcast on it until the country is set."
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
  }

  Row {
    width: parent.width
    spacing: Style.space(8)

    Button {
      width: root.isOn ? (parent.width - parent.spacing) / 2 : parent.width
      iconText: ""
      text: root.status.configured ? "Save" : "Save hotspot"
      fontSize: Style.font.bodySmall
      bordered: true
      selected: true
      onClicked: root.save()
    }

    Button {
      visible: root.isOn
      width: (parent.width - parent.spacing) / 2
      iconText: "󰐲"
      text: "Show QR code"
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.qrRequested(root.status.qrInterface || root.status.interface, root.status.ssid)
    }
  }

  PanelSeparator {
    visible: root.isOn
    width: parent.width
  }

  Text {
    visible: root.isOn
    textFormat: Text.PlainText
    text: "CONNECTED DEVICES"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    font.letterSpacing: 1.2
  }

  Text {
    visible: root.isOn && root.status.clients.length === 0
    textFormat: Text.PlainText
    text: "No devices yet"
    color: root.dimmed
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Repeater {
    model: root.isOn ? root.status.clients : []

    Item {
      id: clientRow

      required property var modelData

      width: parent.width
      height: clientName.implicitHeight + Style.space(4)

      Text {
        id: clientName
        anchors.left: parent.left
        textFormat: Text.PlainText
        text: clientRow.modelData.name || "Unnamed device"
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: clientRow.modelData.address
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }
}
