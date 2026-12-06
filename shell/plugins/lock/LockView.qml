import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

Item {
  id: root

  property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
  property bool fingerprintConfigured: false
  property bool authenticatingPassword: false
  property string brandingText: ""
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property string passwordText: ""
  property bool syncingPasswordText: false

  readonly property string placeholderText: "Enter Password"
  readonly property int fieldWidth: 381
  readonly property int fieldHeight: 67
  readonly property int outlineThickness: 2
  readonly property int fieldRadius: 0
  readonly property int fieldFontSize: Math.round(Style.font.heading * 1.125)
  readonly property int passwordDotFontSize: Math.round(Style.font.heading * 1.33)
  readonly property int passwordDotLetterSpacing: Math.round(Style.font.heading * 0.19)
  // Space to keep clear on each side of the field for the fingerprint icon
  // (icon width plus a gap) so the centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : 0
  // Shrink the dots to fit once the password outgrows the field, so every
  // keystroke stays visible — otherwise long passwords clip with no feedback.
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0
    ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth)
    : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property int sectionGap: 48
  readonly property int userNameGap: 16
  readonly property int brandingMaxWidth: 1100
  readonly property int brandingMaxFontSize: 36
  readonly property int clockFontSize: 72
  readonly property int dateFontSize: 18
  readonly property int logoSize: 96
  readonly property string logoPath: Quickshell.env("BLOB_PATH") + "/branding/blob_icon.svg"

  readonly property bool inputActive: passwordText.length > 0 || authenticatingPassword
  readonly property color inputBorderColor: errorState
    ? Colors.urgent
    : (inputActive ? Colors.accent : Util.alpha(Colors.lock.text, 0.5))
  readonly property color inputBackground: Util.alpha(Colors.foreground, 0.06)
  readonly property var inputBorderSpec: Border.flat(root.inputBorderColor, root.outlineThickness)

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  function forcePasswordFocus() {
    passwordInput.forceActiveFocus()
  }

  function clearPassword() {
    passwordTextEdited("")
  }

  function syncPasswordText() {
    if (passwordInput.text === passwordText) return
    syncingPasswordText = true
    passwordInput.text = passwordText
    syncingPasswordText = false
  }

  onPasswordTextChanged: syncPasswordText()
  onInputEnabledChanged: {
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }
  Component.onCompleted: {
    syncPasswordText()
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }

  // Measures the masked password at full size; passwordDotScale compares this
  // against the field width to decide how far the dots must shrink to fit.
  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  TextMetrics {
    id: dotMetrics
    font.family: Style.font.family
    font.pixelSize: root.passwordDotFontSize
    font.letterSpacing: root.passwordDotLetterSpacing
    text: "●".repeat(passwordInput.text.length)
  }

  Rectangle {
    anchors.fill: parent
    color: Colors.background

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
      onPositionChanged: root.wakeRequested()
    }

    Column {
      id: clockColumn
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: userNameLabel.visible ? userNameLabel.top : inputField.top
      anchors.bottomMargin: root.sectionGap

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        textFormat: Text.PlainText
        color: Colors.lock.text
        font.family: Style.font.family
        font.pixelSize: root.clockFontSize
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
        textFormat: Text.PlainText
        color: Colors.lock.placeholder
        font.family: Style.font.family
        font.pixelSize: root.dateFontSize
      }
    }

    Text {
      id: branding
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: clockColumn.top
      anchors.bottomMargin: root.sectionGap
      width: Math.min(parent.width * 0.86, root.brandingMaxWidth)
      height: Math.max(0, clockColumn.y - root.sectionGap * 2)
      visible: root.brandingText.length > 0 && height > 0
      text: root.brandingText
      textFormat: Text.PlainText
      color: Colors.lock.text
      font.family: Style.font.family
      font.pixelSize: root.brandingMaxFontSize
      minimumPixelSize: 4
      fontSizeMode: Text.Fit
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignBottom
    }

    Image {
      visible: root.brandingText.length === 0
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: clockColumn.top
      anchors.bottomMargin: root.sectionGap
      width: root.logoSize
      height: root.logoSize
      source: "file://" + root.logoPath
      sourceSize.width: root.logoSize * 2
      sourceSize.height: root.logoSize * 2
      fillMode: Image.PreserveAspectFit
    }

    Text {
      id: userNameLabel
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: inputField.top
      anchors.bottomMargin: root.userNameGap
      visible: root.userName.length > 0
      text: root.userName
      textFormat: Text.PlainText
      color: Colors.lock.placeholder
      font.family: Style.font.family
      font.pixelSize: root.fieldFontSize
    }

    BorderSurface {
      id: inputField
      width: root.fieldWidth
      height: root.fieldHeight
      anchors.centerIn: parent
      color: root.inputBackground
      borderSpec: root.inputBorderSpec
      radius: root.fieldRadius
      clip: true

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop
        // Reserve the fingerprint icon's width on both sides so the centered
        // dots stay symmetric and never slide under the icon as they grow.
        anchors.rightMargin: inputField.borderRight + 18 + root.fingerprintReserve
        anchors.bottomMargin: inputField.borderBottom
        anchors.leftMargin: inputField.borderLeft + 18 + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: "\u25CF"
        passwordMaskDelay: 0
        color: Colors.lock.text
        selectionColor: Colors.lock.selection
        selectedTextColor: Colors.lock.text
        font.family: Style.font.family
        font.pixelSize: text.length > 0 ? Math.max(1, Math.floor(root.passwordDotFontSize * root.passwordDotScale)) : root.fieldFontSize
        font.letterSpacing: text.length > 0 ? root.passwordDotLetterSpacing * root.passwordDotScale : 0
        cursorVisible: activeFocus && root.showPasswordCursor && text.length > 0
        cursorDelegate: Rectangle {
          width: 2
          color: Colors.lock.text
          visible: passwordInput.cursorVisible
        }

        onTextChanged: {
          if (!root.syncingPasswordText) root.passwordTextEdited(text)
          if (text.length > 0) {
            root.wakeRequested()
          }
          if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
        }

        onAccepted: {
          var submitted = root.passwordText
          root.passwordTextEdited("")
          if (submitted.length > 0) root.submitPassword(submitted)
        }

        Keys.onPressed: function(event) {
          root.wakeRequested()
          if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
            root.passwordTextEdited("")
            event.accepted = true
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        anchors.fill: passwordInput
        text: root.authenticatingPassword ? "Checking…" : (root.failureMessage.length > 0 ? root.failureMessage : root.placeholderText)
        visible: passwordInput.text.length === 0
        color: root.authenticatingPassword ? Colors.lock.text : (root.failureMessage.length > 0 ? Colors.lock.textError : Colors.lock.placeholder)
        font.family: Style.font.family
        font.pixelSize: root.fieldFontSize
        font.italic: !root.authenticatingPassword && root.failureMessage.length > 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      // Fingerprint hint pinned inside the field's right edge when a sensor is
      // enrolled, so the user knows they can touch to unlock instead of typing.
      // Matches hyprlock, which draws its fingerprint icon in the same spot.
      Text {
        id: fingerprintIcon
        objectName: "fingerprintIndicator"
        anchors.right: parent.right
        anchors.rightMargin: inputField.borderRight + 18
        anchors.verticalCenter: parent.verticalCenter
        visible: root.fingerprintConfigured
        text: "󰈷"
        color: Colors.lock.placeholder
        font.family: Style.font.family
        font.pixelSize: Math.round(root.fieldFontSize * 1.1)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }
    }
  }
}
