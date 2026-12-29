import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as C
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ParamMeta.js" as ParamMeta
import "MarketplaceValidation.js" as MarketplaceValidation
import "HotkeyKeys.js" as HotkeyKeys

// Settings that apply to the screensaver as a whole, rather than to one
// animation.
ColumnLayout {
  id: root

  property bool screensaverEnabled: true
  property string mode: "random"
  property string selectedAnimation: "terrarium"
  property var animationOptions: []
  property int screensaverDelaySeconds: 150
  property int lockDelaySeconds: 300
  property bool barIconEnabled: true
  property string mediaStayAwake: "video"
  property string spectrumAudioMode: "rotation"
  property bool nowPlayingEnabled: true
  property string nowPlayingCorner: "bottom-left"
  property string nowPlayingVisibility: "dim"

  // Deliberately not named modeChanged/selectedAnimationChanged: QML
  // already generates those for the properties above, and redeclaring
  // them makes the whole component fail to load.
  signal enabledToggled(bool value)
  signal modeSelected(string value)
  signal animationSelected(string value)
  signal screensaverDelayChanged(int seconds)
  signal lockDelayChanged(int seconds)
  signal previewRequested()
  signal barIconToggled(bool value)
  signal mediaStayAwakeSelected(string value)
  signal spectrumAudioModeSelected(string value)
  signal nowPlayingToggled(bool value)
  signal nowPlayingCornerSelected(string value)
  signal nowPlayingVisibilitySelected(string value)

  // Clipboard operation state — one per button, kept simple.
  property string menuCopyStatus: ""   // "", "copied", "error"
  property string hotkeyText: ""       // user types their key here
  property string hotkeyCopyStatus: "" // "", "copied", "error"

  spacing: Style.spacing.xl

  Text {
    Layout.fillWidth: true
    text: "General"
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.heading
  }

  Toggle {
    Layout.fillWidth: true
    label: "Screensaver enabled"
    description: "Turn the whole screensaver off without uninstalling the plugin. The lock screen still works."
    checked: root.screensaverEnabled
    onClicked: root.enabledToggled(!root.screensaverEnabled)
  }

  Toggle {
    Layout.fillWidth: true
    label: "Show bar icon"
    description: "Show a quick-access button in the status bar that opens this settings panel. You can also manage this from the bar widget settings."
    checked: root.barIconEnabled
    onClicked: root.barIconToggled(!root.barIconEnabled)
  }

  LabeledDropdown {
    Layout.fillWidth: true
    label: "Launch mode"
    description: "Random picks a different enabled animation each time, weighted per animation. Single always plays the same one."
    value: root.mode
    options: ["random", "single"]
    onChanged: function (v) { root.modeSelected(v) }
  }

  LabeledDropdown {
    Layout.fillWidth: true
    visible: root.mode === "single"
    label: "Animation to play"
    description: "The animation shown every time the screensaver starts."
    value: root.selectedAnimation
    options: root.animationOptions
    onChanged: function (v) { root.animationSelected(v) }
  }

  PanelSeparator { Layout.fillWidth: true }

  PanelSectionHeader { text: "Timing" }

  LabeledSlider {
    Layout.fillWidth: true
    label: "Screensaver after"
    description: "How long the machine sits idle before the screensaver starts."
    valueText: ParamMeta.formatDuration(displayValue)
    value: root.screensaverDelaySeconds
    minimum: 10
    maximum: 3600
    step: 5
    integer: true
    onReleased: function (v) { root.screensaverDelayChanged(Math.round(v)) }
  }

  LabeledSlider {
    Layout.fillWidth: true
    label: "Lock after"
    description: "How long the machine sits idle before the screen locks. Set this longer than the screensaver delay, or the screensaver never gets a chance to show."
    valueText: ParamMeta.formatDuration(displayValue)
    value: root.lockDelaySeconds
    minimum: 10
    maximum: 3600
    step: 5
    integer: true
    onReleased: function (v) { root.lockDelayChanged(Math.round(v)) }
  }

  LabeledDropdown {
    Layout.fillWidth: true
    label: "Stay awake while playing"
    description: "Hold off the screensaver and lock during playback; the countdown starts over when it stops. video: only while a video plays (YouTube, mpv, VLC) — music in the background still lets the screensaver start. all: any video or music. off: never."
    value: root.mediaStayAwake
    options: ["video", "all", "off"]
    onChanged: function (v) { root.mediaStayAwakeSelected(v) }
  }

  LabeledDropdown {
    Layout.fillWidth: true
    label: "Spectrum audio trigger"
    description: "How the built-in Spectrum music visualizer behaves when audio is playing (it is never auto-picked when silent). rotation: joins the weighted random pool. always: plays Spectrum whenever audio is playing. Also editable on Spectrum's page."
    value: root.spectrumAudioMode
    options: ["rotation", "always"]
    onChanged: function (v) { root.spectrumAudioModeSelected(v) }
  }

  Text {
    Layout.fillWidth: true
    visible: root.lockDelaySeconds <= root.screensaverDelaySeconds
    text: "The lock currently fires at or before the screensaver, so the screensaver will not be seen."
    textFormat: Text.PlainText
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  PanelSeparator { Layout.fillWidth: true }

  PanelSectionHeader { text: "Now Playing" }

  Toggle {
    Layout.fillWidth: true
    label: "Show Now Playing card"
    description: "Display track title, artist, album art, and playback progress over the running screensaver when music is playing. Media and volume keys pass through without dismissing."
    checked: root.nowPlayingEnabled
    onClicked: root.nowPlayingToggled(!root.nowPlayingEnabled)
  }

  LabeledDropdown {
    Layout.fillWidth: true
    visible: root.nowPlayingEnabled
    label: "Now Playing corner"
    description: "Which corner of each screensaver monitor displays the Now Playing card."
    value: root.nowPlayingCorner
    options: ["bottom-left", "bottom-right", "top-left", "top-right"]
    onChanged: function (v) { root.nowPlayingCornerSelected(v) }
  }

  LabeledDropdown {
    Layout.fillWidth: true
    visible: root.nowPlayingEnabled
    label: "Now Playing visibility"
    description: "dim: full brightness for 5s on start or track change, then dims softly. autohide: fades out after 6s between track changes. always: full brightness while playing."
    value: root.nowPlayingVisibility
    options: ["dim", "autohide", "always"]
    onChanged: function (v) { root.nowPlayingVisibilitySelected(v) }
  }

  PanelSeparator { Layout.fillWidth: true }

  Button {
    text: "Preview now"
    onClicked: root.previewRequested()
  }

  Text {
    Layout.fillWidth: true
    // Deliberately different from the per-animation preview button: this
    // one exercises the real selection, which is how you check whether
    // your weighting feels right.
    text: root.mode === "single"
      ? "Runs the screensaver full screen, playing the animation chosen above. Move the mouse or press a key to dismiss it."
      : "Runs the screensaver full screen, picking an animation at random exactly as it would on idle — so run it a few times to check your weights. To preview one specific animation, open it on the left instead."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  // ------------------------------------------------------------------ //
  //  Getting started                                                     //
  // ------------------------------------------------------------------ //

  PanelSeparator { Layout.fillWidth: true }

  PanelSectionHeader { text: "Getting started" }

  Text {
    Layout.fillWidth: true
    text: "The bar icon above is the easiest way to open this panel. You can also add this panel to the Omarchy settings menu, or bind a keyboard shortcut — the snippets below show how."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  // ── Settings menu ──────────────────────────────────────────────────── //

  Text {
    Layout.fillWidth: true
    text: "Add to Omarchy settings menu"
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.subtitle
  }

  Text {
    Layout.fillWidth: true
    text: "Add the following entry to ~/.config/omarchy/extensions/omarchy-menu.jsonc (create the file if it doesn't exist). Changes are merged live — no shell restart needed."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  // Code block — menu snippet
  Rectangle {
    Layout.fillWidth: true
    color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.06)
    radius: Style.cornerRadius
    implicitHeight: menuSnippet.implicitHeight + Style.spacing.lg * 2

    Text {
      id: menuSnippet
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.spacing.lg
      text: "\"setup.ascii-screensaver\": {\n  \"icon\": \"󱄄\",\n  \"label\": \"ASCII Screensaver\",\n  \"action\": \"omarchy-shell shell summon io.github.evol-luci.ascii-screensaver '{}'\"\n}"
      textFormat: Text.PlainText
      color: Commons.Color.foreground
      font.family: "monospace"
      font.pixelSize: Style.font.caption
      wrapMode: Text.WrapAnywhere
    }
  }

  RowLayout {
    spacing: Style.spacing.md

    Button {
      text: root.menuCopyStatus === "copied" ? "Copied!" : (root.menuCopyStatus === "error" ? "Copy failed" : "Copy snippet")
      enabled: root.menuCopyStatus !== "copied"
      onClicked: menuCopyProc.run()
    }

    Text {
      visible: root.menuCopyStatus === "copied"
      text: "Paste into ~/.config/omarchy/extensions/omarchy-menu.jsonc"
      textFormat: Text.PlainText
      color: Commons.Color.muted
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      Layout.fillWidth: true
    }

    Text {
      visible: root.menuCopyStatus === "error"
      text: "wl-copy not found — copy the snippet manually."
      textFormat: Text.PlainText
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      Layout.fillWidth: true
    }
  }

  // ── Keyboard shortcut ──────────────────────────────────────────────── //

  Text {
    Layout.fillWidth: true
    text: "Bind a keyboard shortcut"
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.subtitle
  }

  Text {
    Layout.fillWidth: true
    text: "Add this line to your Hyprland config (usually ~/.config/hypr/hyprland.conf). Replace F12 with your preferred key. Changes take effect immediately."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  // Key entry field
  RowLayout {
    Layout.fillWidth: true
    spacing: Style.spacing.md

    Text {
      text: "Key:"
      textFormat: Text.PlainText
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }

    // Deliberately NOT a TextField. An editable QQuickTextInput connects the
    // clipboard's dataChanged to q_canPasteChanged, which reads the offered
    // mime data whenever the field is editable; Qt's Wayland data-offer reader
    // appends until EOF with a per-read wait and no total byte or time ceiling,
    // so a hostile clipboard client could block this shell's GUI thread without
    // the user ever pasting. A keybind is a key, not free text, so capture the
    // keypress directly and keep no text input in the scene at all.
    Rectangle {
      id: hotkeyField
      implicitWidth: Style.space(80)
      implicitHeight: Style.space(24)
      color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.08)
      border.color: hotkeyField.activeFocus
        ? Commons.Color.accent
        : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.2)
      border.width: Style.normalBorderWidth
      radius: Style.cornerRadius

      activeFocusOnTab: true
      Accessible.role: Accessible.Button
      Accessible.name: "Screensaver hotkey"
      Accessible.description: "Click, then press the key to bind"

      Text {
        anchors.centerIn: parent
        text: hotkeyField.activeFocus && root.hotkeyText === ""
          ? "press a key…"
          : (root.hotkeyText !== "" ? root.hotkeyText : "F12")
        textFormat: Text.PlainText
        color: root.hotkeyText !== "" ? Commons.Color.foreground : Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: hotkeyField.forceActiveFocus()
      }

      Keys.onPressed: function(event) {
        // Backspace and Delete clear, so a mis-set key is recoverable.
        // Escape is deliberately NOT handled: Panel.qml declares a
        // Shortcut { sequence: "Escape" } to close the panel, and a QML
        // Shortcut resolves at window level before item key handlers, so
        // accepting Escape here cannot stop the panel closing anyway.
        if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
          root.hotkeyText = ""
          root.hotkeyCopyStatus = ""
          event.accepted = true
          return
        }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) return
        var name = HotkeyKeys.hyprlandKeyName(event.key, event.text)
        if (name !== "") {
          root.hotkeyText = name
          root.hotkeyCopyStatus = ""
        }
        event.accepted = true
      }
    }
  }

  // Code block — hyprland bind snippet (updates live as user types)
  Rectangle {
    Layout.fillWidth: true
    color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.06)
    radius: Style.cornerRadius
    implicitHeight: hyprSnippet.implicitHeight + Style.spacing.lg * 2

    Text {
      id: hyprSnippet
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.spacing.lg
      text: "bind = SUPER, " + (root.hotkeyText.trim() !== "" ? root.hotkeyText.trim() : "F12")
            + ", exec, omarchy-shell shell summon io.github.evol-luci.ascii-screensaver '{}'"
      textFormat: Text.PlainText
      color: Commons.Color.foreground
      font.family: "monospace"
      font.pixelSize: Style.font.caption
      wrapMode: Text.WrapAnywhere
    }
  }

  RowLayout {
    spacing: Style.spacing.md

    Button {
      text: root.hotkeyCopyStatus === "copied"
        ? "Copied!"
        : ((root.hotkeyCopyStatus === "error" || root.hotkeyCopyStatus === "invalid") ? "Copy failed" : "Copy snippet")
      enabled: root.hotkeyCopyStatus !== "copied"
      onClicked: hotkeyCopyProc.run()
    }

    Text {
      visible: root.hotkeyCopyStatus === "copied"
      text: "Paste into ~/.config/hypr/hyprland.conf"
      textFormat: Text.PlainText
      color: Commons.Color.muted
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      Layout.fillWidth: true
    }

    Text {
      visible: root.hotkeyCopyStatus === "invalid"
      text: "That isn't a key name — use letters, digits or underscores, like F12 or XF86_AudioPlay."
      textFormat: Text.PlainText
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      Layout.fillWidth: true
    }

    Text {
      visible: root.hotkeyCopyStatus === "error"
      text: "wl-copy not found — copy the snippet manually."
      textFormat: Text.PlainText
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      Layout.fillWidth: true
    }
  }

  // ── Clipboard processes ────────────────────────────────────────────── //

  // Both copy paths hand the snippet to wl-copy as a single argv element.
  // They used to build `bash -c "printf '%s' <JSON.stringify(snippet)> | wl-copy"`:
  // JSON quoting is not shell quoting, so inside those double quotes `$(...)`
  // and backticks were still expanded by bash, and an operation presented as
  // "copy this text" could execute part of it. `--` keeps a snippet that
  // starts with a dash from being read as an option, and -n preserves the
  // old no-trailing-newline behaviour of printf '%s'.
  function _copyCommand(snippet) {
    return ["wl-copy", "-n", "--", snippet]
  }

  Process {
    id: menuCopyProc

    function run() {
      var snippet = "\"setup.ascii-screensaver\": {\n  \"icon\": \"󱄄\",\n  \"label\": \"ASCII Screensaver\",\n  \"action\": \"omarchy-shell shell summon io.github.evol-luci.ascii-screensaver '{}'\"\n}"
      menuCopyProc.command = root._copyCommand(snippet)
      menuCopyProc.running = true
    }

    onExited: function(exitCode) {
      root.menuCopyStatus = (exitCode === 0) ? "copied" : "error"
      if (exitCode === 0) menuResetTimer.restart()
    }
  }

  Timer {
    id: menuResetTimer
    interval: 4000
    repeat: false
    onTriggered: root.menuCopyStatus = ""
  }

  Process {
    id: hotkeyCopyProc

    function run() {
      var key = root.hotkeyText.trim() !== "" ? root.hotkeyText.trim() : "F12"
      // Defence in depth: the snippet no longer passes through a shell, but a
      // key that isn't a key would produce a broken binding anyway.
      if (!MarketplaceValidation.isValidHotkeyKey(key)) {
        root.hotkeyCopyStatus = "invalid"
        return
      }
      var snippet = "bind = SUPER, " + key + ", exec, omarchy-shell shell summon io.github.evol-luci.ascii-screensaver '{}'"
      hotkeyCopyProc.command = root._copyCommand(snippet)
      hotkeyCopyProc.running = true
    }

    onExited: function(exitCode) {
      root.hotkeyCopyStatus = (exitCode === 0) ? "copied" : "error"
      if (exitCode === 0) hotkeyResetTimer.restart()
    }
  }

  Timer {
    id: hotkeyResetTimer
    interval: 4000
    repeat: false
    onTriggered: root.hotkeyCopyStatus = ""
  }

  Item { Layout.fillHeight: true }
}
