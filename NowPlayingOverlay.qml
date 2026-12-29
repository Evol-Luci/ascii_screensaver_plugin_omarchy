import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "NowPlayingModel.js" as NowPlayingModel

// Passive, click-through layer-shell overlay displaying the active MPRIS
// track over the running screensaver. Hosted by Service.qml so the browser
// viewer's sandbox and network isolation stay completely untouched.
Item {
  id: root

  property bool screensaverActive: false
  property var visualizerMonitors: []
  property bool enabled: true
  property string corner: "bottom-left"
  property string visibilityMode: "dim"
  // Optional predicate (player) => bool supplied by Service.qml so music
  // players are preferred over video players.
  property var isVideoPlayerFn: null

  readonly property bool overlayActive: root.screensaverActive
    || (root.visualizerMonitors && root.visualizerMonitors.length > 0)
  readonly property string resolvedCorner: NowPlayingModel.normalizeCorner(root.corner)
  readonly property string resolvedVisibility: NowPlayingModel.normalizeVisibility(root.visibilityMode)

  property string _lastPlayerId: ""
  property string _lastTrackKey: ""
  property bool _wasPlaying: false
  property bool _brightPhase: false
  property bool _pausedConfirming: false
  property bool _creditsDelayActive: false
  property real _polledPosition: 0

  readonly property var activePlayer: {
    var players = Mpris.players.values
    return NowPlayingModel.selectPlayer(players, root.isVideoPlayerFn, root._lastPlayerId)
  }

  readonly property bool isPlaying: !!(activePlayer && activePlayer.isPlaying)
  readonly property string trackTitle: activePlayer ? String(activePlayer.trackTitle || "").trim() : ""
  readonly property string trackArtist: activePlayer ? String(activePlayer.trackArtist || "").trim() : ""
  readonly property string trackAlbum: activePlayer ? String(activePlayer.trackAlbum || "").trim() : ""
  readonly property string safeArtUrl: activePlayer ? NowPlayingModel.sanitizeArtUrl(activePlayer.trackArtUrl) : ""
  readonly property string currentTrackKey: NowPlayingModel.trackKey(activePlayer)
  readonly property bool hasTrack: currentTrackKey !== ""

  readonly property real trackLength: activePlayer && activePlayer.lengthSupported && activePlayer.length > 0
    ? activePlayer.length : 0
  readonly property bool hasProgress: trackLength > 0 && activePlayer && activePlayer.positionSupported
  readonly property real progress: NowPlayingModel.progressRatio(root._polledPosition, root.trackLength)

  readonly property real targetOpacity: NowPlayingModel.cardOpacity({
    enabled: root.enabled,
    screensaverActive: root.overlayActive,
    hasTrack: root.hasTrack,
    creditsDelayActive: root._creditsDelayActive,
    isPlaying: root.isPlaying,
    pausedConfirming: root._pausedConfirming,
    brightPhase: root._brightPhase,
    visibility: root.resolvedVisibility
  })

  // Mount overlay surfaces only while a screensaver or standalone visualizer
  // is active and enabled with a track to display.
  readonly property bool shouldMount: root.overlayActive && root.enabled && root.hasTrack

  readonly property var targetScreens: {
    if (!root.shouldMount) return []
    if (root.screensaverActive) return Quickshell.screens
    var wanted = root.visualizerMonitors || []
    var out = []
    for (var i = 0; i < Quickshell.screens.length; i++) {
      var s = Quickshell.screens[i]
      if (s && wanted.indexOf(s.name) !== -1) out.push(s)
    }
    return out
  }

  function _triggerBrightPhase() {
    root._brightPhase = true
    if (root.resolvedVisibility === "always") {
      brightTimer.stop()
      return
    }
    brightTimer.interval = root.resolvedVisibility === "autohide" ? 6000 : 5000
    brightTimer.restart()
  }

  function _syncPosition() {
    if (root.activePlayer && root.activePlayer.positionSupported) {
      root._polledPosition = root.activePlayer.position
    } else {
      root._polledPosition = 0
    }
  }

  onOverlayActiveChanged: {
    if (root.overlayActive) {
      root._pausedConfirming = false
      pauseConfirmTimer.stop()
      root._syncPosition()
      if (root.screensaverActive && root.resolvedCorner === "bottom-right") {
        // Viewer's initial credits popup sits in bottom-right for ~6.5 s.
        root._creditsDelayActive = true
        creditsDelayTimer.restart()
      } else {
        root._creditsDelayActive = false
        creditsDelayTimer.stop()
        if (root.isPlaying && root.hasTrack) root._triggerBrightPhase()
      }
    } else {
      root._brightPhase = false
      root._pausedConfirming = false
      root._creditsDelayActive = false
      root._lastPlayerId = ""
      root._lastTrackKey = ""
      root._wasPlaying = false
      brightTimer.stop()
      pauseConfirmTimer.stop()
      creditsDelayTimer.stop()
    }
  }

  function _setLastPlayerId(pid) {
    var next = String(pid || "")
    if (next === root._lastPlayerId) return
    Qt.callLater(function() { root._lastPlayerId = next })
  }

  onActivePlayerChanged: {
    var p = root.activePlayer
    if (p && p.isPlaying) {
      root._setLastPlayerId(p.dbusName || p.identity || "")
    }
    root._syncPosition()
  }

  onCurrentTrackKeyChanged: {
    if (!root.overlayActive) return
    if (root.currentTrackKey !== "" && root.currentTrackKey !== root._lastTrackKey) {
      root._lastTrackKey = root.currentTrackKey
      root._syncPosition()
      if (root.isPlaying) root._triggerBrightPhase()
    }
  }

  onIsPlayingChanged: {
    if (!root.overlayActive) {
      root._wasPlaying = root.isPlaying
      return
    }
    if (root.isPlaying) {
      if (root.activePlayer) {
        root._setLastPlayerId(root.activePlayer.dbusName || root.activePlayer.identity || "")
      }
      root._pausedConfirming = false
      pauseConfirmTimer.stop()
      root._syncPosition()
      root._triggerBrightPhase()
    } else if (root._wasPlaying) {
      // Transitioned Playing -> Paused/Stopped while overlay is active.
      var isPaused = root.activePlayer && root.activePlayer.playbackState === MprisPlaybackState.Paused
      if (isPaused && root.hasTrack) {
        root._pausedConfirming = true
        root._brightPhase = false
        brightTimer.stop()
        root._syncPosition()
        pauseConfirmTimer.restart()
      } else {
        root._pausedConfirming = false
        root._brightPhase = false
        brightTimer.stop()
        pauseConfirmTimer.stop()
        root._setLastPlayerId("")
      }
    }
    root._wasPlaying = root.isPlaying
  }

  onResolvedVisibilityChanged: {
    if (root.overlayActive && root.isPlaying && root.hasTrack) {
      root._triggerBrightPhase()
    }
  }

  Timer {
    id: brightTimer
    interval: 5000
    repeat: false
    onTriggered: root._brightPhase = false
  }

  Timer {
    id: pauseConfirmTimer
    interval: 5000
    repeat: false
    onTriggered: {
      root._pausedConfirming = false
      if (!root.isPlaying) root._lastPlayerId = ""
    }
  }

  Timer {
    id: creditsDelayTimer
    interval: 6500
    repeat: false
    onTriggered: {
      root._creditsDelayActive = false
      if (root.overlayActive && root.isPlaying && root.hasTrack) {
        root._triggerBrightPhase()
      }
    }
  }

  // Poll position at 1 Hz only while the card is actually visible and playing.
  Timer {
    id: positionTimer
    interval: 1000
    repeat: true
    running: root.shouldMount && root.isPlaying && root.hasProgress && root.targetOpacity > 0
    onTriggered: root._syncPosition()
  }

  Variants {
    model: root.targetScreens

    PanelWindow {
      id: overlayWindow
      required property var modelData
      screen: modelData
      visible: card.opacity > 0.01

      WlrLayershell.namespace: "ascii-screensaver-now-playing"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      color: "transparent"

      anchors { top: true; bottom: true; left: true; right: true }

      // Empty input mask: 100% click-through so pointer movement and clicks
      // reach the screensaver dismiss shield underneath.
      mask: Region {}

      readonly property bool onTop: root.resolvedCorner.indexOf("top-") === 0
      readonly property bool onRight: root.resolvedCorner.indexOf("-right") !== -1

      Rectangle {
        id: card
        width: Style.space(320)
        implicitHeight: cardRow.implicitHeight + Style.spacing.lg * 2
        height: implicitHeight
        radius: Style.cornerRadius
        color: Qt.rgba(Commons.Color.background.r, Commons.Color.background.g, Commons.Color.background.b, 0.88)
        border.width: Style.normalBorderWidth
        border.color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.18)

        anchors.left: overlayWindow.onRight ? undefined : parent.left
        anchors.right: overlayWindow.onRight ? parent.right : undefined
        anchors.top: overlayWindow.onTop ? parent.top : undefined
        anchors.bottom: overlayWindow.onTop ? undefined : parent.bottom
        anchors.margins: Style.space(32)

        opacity: root.targetOpacity
        Behavior on opacity {
          NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic }
        }

        RowLayout {
          id: cardRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Style.spacing.lg
          spacing: Style.spacing.md

          // Album art (or themed music icon fallback)
          Rectangle {
            Layout.preferredWidth: Style.space(56)
            Layout.preferredHeight: Style.space(56)
            Layout.alignment: Qt.AlignVCenter
            radius: Style.cornerRadius
            clip: true
            color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.08)
            border.width: Style.normalBorderWidth
            border.color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.14)

            Image {
              id: artImage
              anchors.fill: parent
              source: root.safeArtUrl
              asynchronous: true
              cache: true
              fillMode: Image.PreserveAspectCrop
              sourceSize: Qt.size(128, 128)
              visible: root.safeArtUrl !== "" && status === Image.Ready
            }

            Text {
              anchors.centerIn: parent
              visible: !artImage.visible
              text: "\uDB80\uDF88"
              textFormat: Text.PlainText
              color: Commons.Color.accent
              font.family: Style.font.family
              font.pixelSize: Style.font.heading
            }
          }

          // Metadata + progress
          ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Style.spacing.xs

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.spacing.sm

              Text {
                Layout.fillWidth: true
                text: root.trackTitle !== "" ? root.trackTitle : "Unknown Track"
                textFormat: Text.PlainText
                color: Commons.Color.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                font.bold: true
                elide: Text.ElideRight
                maximumLineCount: 1
              }

              Text {
                text: root.isPlaying ? "\uF04B" : "\uF04C"
                textFormat: Text.PlainText
                color: root.isPlaying ? Commons.Color.accent : Commons.Color.muted
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
              }
            }

            Text {
              Layout.fillWidth: true
              visible: text !== ""
              text: root.trackArtist !== "" ? root.trackArtist : root.trackAlbum
              textFormat: Text.PlainText
              color: Commons.Color.muted
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
              maximumLineCount: 1
            }

            // Progress bar + timestamps
            ColumnLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.spacing.xxs
              visible: root.hasProgress
              spacing: Style.spacing.xxs

              Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Style.space(3)
                radius: Style.space(2)
                color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.16)

                Rectangle {
                  anchors.left: parent.left
                  anchors.top: parent.top
                  anchors.bottom: parent.bottom
                  width: Math.round(parent.width * root.progress)
                  radius: parent.radius
                  color: root.isPlaying ? Commons.Color.accent : Commons.Color.muted
                }
              }

              RowLayout {
                Layout.fillWidth: true

                Text {
                  text: NowPlayingModel.formatTime(root._polledPosition)
                  textFormat: Text.PlainText
                  color: Commons.Color.muted
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                }

                Item { Layout.fillWidth: true }

                Text {
                  text: NowPlayingModel.formatTime(root.trackLength)
                  textFormat: Text.PlainText
                  color: Commons.Color.muted
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }
        }
      }
    }
  }
}
