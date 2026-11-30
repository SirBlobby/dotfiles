import QtQuick
import Quickshell.Services.Mpris
import qs.Commons
import qs.Ui

Column {
  id: root

  property bool active: false
  property string chosenPlayerKey: ""

  readonly property var players: (Mpris.players ? Mpris.players.values : []).filter(function(player) {
    return player && String(player.dbusName || "").indexOf("playerctld") === -1 && (player.trackTitle || player.trackArtist)
  })
  readonly property var player: pickPlayer()
  readonly property bool hasPlayer: player !== null
  readonly property bool hasArt: hasPlayer && String(player.trackArtUrl || "") !== "" && artImage.status !== Image.Error
  readonly property real length: hasPlayer && player.lengthSupported ? player.length : 0
  readonly property color dimmed: Qt.darker(Colors.foreground, 1.5)
  property real position: 0
  property bool seeking: false

  function playerKey(player) {
    return player ? String(player.dbusName || player.identity || "") : ""
  }

  function pickPlayer() {
    var list = root.players
    if (list.length === 0) return null
    for (var index = 0; index < list.length; index++) if (playerKey(list[index]) === root.chosenPlayerKey) return list[index]
    for (var playing = 0; playing < list.length; playing++) if (list[playing].isPlaying) return list[playing]
    return list[0]
  }

  function clock(seconds) {
    var total = Math.max(0, Math.floor(seconds))
    var hours = Math.floor(total / 3600)
    var minutes = Math.floor((total % 3600) / 60)
    var rest = total % 60
    var paddedRest = rest < 10 ? "0" + rest : String(rest)
    if (hours > 0) return hours + ":" + (minutes < 10 ? "0" + minutes : minutes) + ":" + paddedRest
    return minutes + ":" + paddedRest
  }

  function syncPosition() {
    if (!root.hasPlayer || root.seeking) return
    root.player.positionChanged()
    root.position = root.player.position
  }

  function loopIcon() {
    if (!root.hasPlayer) return ""
    return root.player.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
  }

  function cycleLoop() {
    if (!root.hasPlayer || !root.player.loopSupported) return
    var state = root.player.loopState
    root.player.loopState = state === MprisLoopState.None ? MprisLoopState.Playlist
      : (state === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None)
  }

  onPlayerChanged: syncPosition()

  spacing: Style.spaceReal(10)

  Timer {
    interval: 1000
    running: root.active && root.hasPlayer
    repeat: true
    triggeredOnStart: true
    onTriggered: root.syncPosition()
  }

  Text {
    visible: !root.hasPlayer
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    textFormat: Text.PlainText
    text: "Nothing playing"
    color: Util.alpha(Colors.foreground, 0.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Item {
    visible: root.hasPlayer
    width: parent.width
    height: Math.max(cover.height, details.implicitHeight)

    Rectangle {
      id: cover
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: Style.spaceReal(72)
      height: width
      radius: Style.cornerRadius
      color: Util.alpha(Colors.background, Style.cardFillAlpha)
      border.width: Style.cardBorderWidth
      border.color: Util.alpha(Colors.blue, Style.cardBorderAlpha)
      clip: true

      Image {
        id: artImage
        anchors.fill: parent
        anchors.margins: Style.cardBorderWidth
        source: root.hasPlayer ? String(root.player.trackArtUrl || "") : ""
        visible: root.hasArt
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        sourceSize.width: Math.round(parent.width * 2)
        sourceSize.height: Math.round(parent.height * 2)
      }

      Text {
        anchors.centerIn: parent
        visible: !root.hasArt || artImage.status !== Image.Ready
        textFormat: Text.PlainText
        text: ""
        color: Util.alpha(Colors.foreground, 0.6)
        font.family: Style.font.family
        font.pixelSize: Style.font.title
      }
    }

    Column {
      id: details
      anchors.left: cover.right
      anchors.leftMargin: Style.spaceReal(14)
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.spaceReal(3)

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.hasPlayer ? (root.player.trackTitle || "Unknown track") : ""
        color: Colors.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.hasPlayer ? [root.player.trackArtist, root.player.trackAlbum].filter(function(part) { return part }).join("  ·  ") : ""
        color: Util.alpha(Colors.foreground, 0.75)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        width: parent.width
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.hasPlayer ? String(root.player.identity || "").toUpperCase() : ""
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 1.2
      }
    }
  }

  Column {
    visible: root.hasPlayer && root.length > 0
    width: parent.width
    spacing: Style.spaceReal(4)

    PanelSlider {
      width: parent.width
      minimum: 0
      maximum: Math.max(1, root.length)
      step: 1
      value: Math.min(root.position, root.length)
      enabled: root.hasPlayer && root.player.canSeek
      fillColor: Colors.blue
      knobColor: Colors.foreground
      onReleased: function(value) {
        if (!root.hasPlayer || !root.player.canSeek) return
        root.player.position = value
        root.position = value
      }
    }

    Item {
      width: parent.width
      height: elapsedText.implicitHeight

      Text {
        id: elapsedText
        anchors.left: parent.left
        textFormat: Text.PlainText
        text: root.clock(root.position)
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Text {
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: "-" + root.clock(root.length - root.position)
        color: root.dimmed
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }
    }
  }

  Item {
    visible: root.hasPlayer
    width: parent.width
    height: playButton.implicitHeight

    CardIconButton {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      visible: root.hasPlayer && root.player.shuffleSupported
      icon: ""
      active: root.hasPlayer && root.player.shuffle
      onActivated: root.player.shuffle = !root.player.shuffle
    }

    Row {
      anchors.centerIn: parent
      spacing: Style.spaceReal(14)

      CardIconButton {
        anchors.verticalCenter: parent.verticalCenter
        icon: ""
        opacity: root.hasPlayer && root.player.canGoPrevious ? 1 : 0.35
        onActivated: if (root.player.canGoPrevious) root.player.previous()
      }

      Rectangle {
        id: playButton
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: Style.spaceReal(40)
        width: implicitHeight
        radius: Style.cornerRadius
        color: playMouse.containsMouse ? Util.alpha(Colors.blue, 0.35) : Util.alpha(Colors.blue, 0.22)

        Text {
          anchors.centerIn: parent
          anchors.horizontalCenterOffset: root.hasPlayer && root.player.isPlaying ? 0 : 1
          textFormat: Text.PlainText
          text: root.hasPlayer && root.player.isPlaying ? "" : ""
          color: Colors.blue
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        MouseArea {
          id: playMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (root.player.canTogglePlaying) root.player.togglePlaying()
        }
      }

      CardIconButton {
        anchors.verticalCenter: parent.verticalCenter
        icon: ""
        opacity: root.hasPlayer && root.player.canGoNext ? 1 : 0.35
        onActivated: if (root.player.canGoNext) root.player.next()
      }
    }

    CardIconButton {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.hasPlayer && root.player.loopSupported
      icon: root.loopIcon()
      active: root.hasPlayer && root.player.loopState !== MprisLoopState.None
      onActivated: root.cycleLoop()
    }
  }

  Flow {
    visible: root.players.length > 1
    width: parent.width
    spacing: Style.spaceReal(6)

    Repeater {
      model: root.players

      Button {
        required property var modelData

        text: (modelData.isPlaying ? "  " : "") + String(modelData.identity || "Player")
        fontSize: Style.font.caption
        bordered: true
        selected: root.player === modelData
        onClicked: root.chosenPlayerKey = root.playerKey(modelData)
      }
    }
  }
}
