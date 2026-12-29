import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import "IdleModel.js" as IdleModel
import "ConfigPaths.js" as ConfigPaths

Item {
  id: root

  // Injected by omarchy-shell (the first-party service loader).
  property var shell: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string stayAwakeStateDir: home + "/.local/state/omarchy/indicators"
  readonly property string stayAwakeStatePath: stayAwakeStateDir + "/stay-awake"
  readonly property int defaultScreensaverSeconds: 150
  readonly property int defaultLockSeconds: 300
  readonly property var idleConfig: shell && shell.shellConfig && shell.shellConfig.idle
    ? shell.shellConfig.idle : (shell && shell.idleConfig ? shell.idleConfig : ({}))
  // Plugin-owned override, set from the native settings panel and stored
  // in our own screensaver-config.json — preferred over the shared
  // idleConfig when present, since third-party plugins have no sanctioned
  // write path to shell.json's idle.* keys.
  readonly property int screensaverTimeoutSeconds: secondsFromConfig(
    ourConfig.screensaverDelaySeconds !== undefined ? ourConfig.screensaverDelaySeconds : idleConfig.screensaver,
    defaultScreensaverSeconds)
  readonly property int lockTimeoutSeconds: secondsFromConfig(
    ourConfig.lockDelaySeconds !== undefined ? ourConfig.lockDelaySeconds : idleConfig.lock,
    defaultLockSeconds)
  readonly property bool screensaverEnabled: screensaverTimeoutSeconds > 0
  readonly property bool lockEnabled: lockTimeoutSeconds > 0
  readonly property bool idleTimersEnabled: screensaverEnabled || lockEnabled
  readonly property int firstIdleTimeoutSeconds: IdleModel.firstIdleTimeout(screensaverTimeoutSeconds, lockTimeoutSeconds)
  readonly property int screensaverDelaySeconds: IdleModel.delayAfterFirstIdle(screensaverTimeoutSeconds, firstIdleTimeoutSeconds)
  readonly property int lockDelaySeconds: IdleModel.delayAfterFirstIdle(lockTimeoutSeconds, firstIdleTimeoutSeconds)
  readonly property bool idleEnabled: stayAwakeStateLoaded && !stayAwake

  // A retimed IdleMonitor can reuse its notification's address and never rebind isIdle; pulsing it off sends the pointer through null.
  // While idle that pulse would read as the user coming back, so retiming waits until they have.
  function retimeIdleMonitor() {
    var timeout = Math.max(1, root.firstIdleTimeoutSeconds)
    if (idleMonitor.isIdle || musicBypassIdleMonitor.isIdle) return
    if (idleMonitor.timeout === timeout && musicBypassIdleMonitor.timeout === timeout) return

    idleMonitor.timeout = timeout
    musicBypassIdleMonitor.timeout = timeout
    if (root.idleEnabled) {
      root.logEvent("idle-monitor-rearm", "timeout=" + timeout)
      idleMonitorRearmTimer.restart()
    }
  }

  onFirstIdleTimeoutSecondsChanged: retimeIdleMonitor()
  // Browsers ask to stay awake during video over D-Bus
  // (org.freedesktop.ScreenSaver), which hypridle used to answer and nothing
  // in the Omarchy shell does — IdleMonitor's respectInhibitors only covers
  // the Wayland idle-inhibit protocol. So watch MPRIS instead: while a player
  // reports Playing, the idle countdown is held off, and it starts fresh once
  // playback stops. By default only video holds it off — music playing in the
  // background is a fine time for the screensaver.
  //   mediaStayAwake: "video" (default) | "all" | "off"
  readonly property string mediaStayAwake: ["video", "all", "off"].indexOf(ourConfig.mediaStayAwake) >= 0
    ? ourConfig.mediaStayAwake : "video"
  readonly property bool mediaPlaying: playingPlayers().length > 0
  readonly property bool videoPlaying: playingPlayers().some(p => root.isVideoPlayer(p))
  readonly property bool rawMediaInhibit: mediaStayAwake === "all" ? mediaPlaying
    : mediaStayAwake === "video" ? videoPlaying : false
  // Debounce rising mediaInhibit by 500 ms so brief track-change metadata
  // blinks in browser music apps (e.g. Tidal / YouTube Music clearing
  // trackAlbum for ~2 ms between songs) don't reset the idle countdown.
  property bool mediaInhibit: false
  // Browser music PWAs (Tidal, Spotify Web, YouTube Music) often hold a
  // Wayland idle inhibitor (zwp_idle_inhibit_manager_v1) on their window.
  // When only music players are inhibiting and mediaStayAwake allows the
  // screensaver during music, bypass those music-only Wayland inhibitors
  // while still respecting inhibitors from games, video players, or calls.
  readonly property bool rawMusicOnlyPlaying: mediaPlaying && !videoPlaying && !mediaInhibit
  property bool debouncedMusicOnlyPlaying: false
  property bool onlyMusicInhibiting: false
  readonly property bool bypassMusicInhibitor: debouncedMusicOnlyPlaying && onlyMusicInhibiting
  // Frozen during an active idle cycle so swapping IdleMonitors mid-cycle
  // never loses idle state or cancels a valid screensaver/lock sequence.
  property bool activeBypassMonitor: false
  readonly property bool nowPlayingEnabled: ourConfig.nowPlayingEnabled !== false
  readonly property string nowPlayingCorner: ["bottom-left", "bottom-right", "top-left", "top-right"].indexOf(ourConfig.nowPlayingCorner) >= 0
    ? ourConfig.nowPlayingCorner : "bottom-left"
  readonly property string nowPlayingVisibility: ["dim", "autohide", "always"].indexOf(ourConfig.nowPlayingVisibility) >= 0
    ? ourConfig.nowPlayingVisibility : "dim"

  function playingPlayers() {
    const out = []
    const players = Mpris.players.values
    for (let i = 0; i < players.length; i++) if (players[i].isPlaying) out.push(players[i])
    return out
  }

  function playingMusicPids() {
    const out = []
    const players = playingPlayers()
    for (let i = 0; i < players.length; i++) {
      if (!root.isVideoPlayer(players[i])) {
        const pid = IdleModel.extractMprisPid(players[i].dbusName)
        if (pid > 0) out.push(pid)
      }
    }
    return out
  }

  function probeMusicInhibitors() {
    if (!root.debouncedMusicOnlyPlaying) {
      root.onlyMusicInhibiting = false
      return
    }
    if (!inhibitorProbe.running) inhibitorProbe.running = true
  }

  // MPRIS has no "this is video" flag, so classify by player and metadata:
  // dedicated music players are music; video players are video unless the
  // file is audio; browsers are video unless the page reports an album
  // (YouTube Music, Spotify/SoundCloud/Bandcamp web set one; YouTube videos
  // leave it empty). Anything unrecognised counts as video — the safe side.
  readonly property var musicApps: ["spotify", "rhythmbox", "lollypop", "amberol", "strawberry", "elisa", "clementine",
    "audacious", "deadbeef", "quodlibet", "quod libet", "cmus", "mpd", "ncspot", "spotify-player", "tauon", "cantata",
    "g4music", "gapless", "euphonica", "tidal", "cider", "youtube music", "plexamp", "feishin", "sonixd", "supersonic"]
  function isVideoPlayer(p) {
    const id = String(p.identity || "").toLowerCase() + " " + String(p.desktopEntry || "").toLowerCase() + " " + String(p.dbusName || "").toLowerCase()
    for (let i = 0; i < root.musicApps.length; i++) if (id.indexOf(root.musicApps[i]) >= 0) return false
    const url = String((p.metadata && p.metadata["xesam:url"]) || "").toLowerCase()
    if (/\.(mp3|flac|ogg|oga|opus|m4a|aac|wav|wma|alac|ape)(\?|$)/.test(url)) return false
    if (/music\.youtube\.com|open\.spotify\.com|soundcloud\.com|bandcamp\.com/.test(url)) return false
    const browser = /chrom|firefox|brave|vivaldi|edge|opera|zen|librewolf|floorp|epiphany/.test(id)
    if (browser && String(p.trackAlbum || "").trim() !== "") return false
    return true
  }
  readonly property string screensaverClass: "org.omarchy.screensaver"
  readonly property string pluginDir: String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, "")
  // Chromium on Wayland ignores --class and derives the window's app_id from
  // the page path instead, so this is what the screensaver windows are
  // actually called. The settings panel's live preview opens preview.html,
  // so it gets a different app_id and is never mistaken for a screensaver.
  readonly property string viewerAppId: "chrome-_" + pluginDir.replace(/\//g, "_") + "_system_viewer.html-Default"
  readonly property string visualizerAppId: "chrome-_" + pluginDir.replace(/\//g, "_") + "_system_visualizer.html-Default"

  property bool stayAwake: false
  property bool stayAwakeStateLoaded: false
  property bool hasPendingStayAwakePersist: false
  property bool pendingStayAwakePersist: false
  property bool idledThisCycle: false
  property bool screensaverStartedThisCycle: false
  property string lastEvent: "starting"
  property string lastEventAt: ""
  property var screensaverWindows: ({})
  property int screensaverWindowCount: 0
  property var visualizerWindows: ({})
  property var visualizerMonitors: []
  property var ourConfig: ({})
  property bool userConfigExists: false

  function secondsFromConfig(value, fallback) {
    return IdleModel.secondsFromConfig(value, fallback)
  }

  function parseOurConfig(jsonText) {
    try {
      var parsed = JSON.parse(jsonText)
      root.ourConfig = (parsed && typeof parsed === "object") ? parsed : ({})
    } catch (e) {
      root.ourConfig = ({})
    }
  }

  function nowIso() {
    return new Date().toISOString()
  }

  function logEvent(event, details) {
    var suffix = details === undefined || details === null || details === "" ? "" : ": " + String(details)
    root.lastEventAt = nowIso()
    root.lastEvent = event + suffix
    console.log("omarchy idle " + root.lastEventAt + " " + root.lastEvent)
  }

  function runProcess(process, label, command) {
    if (process.running) {
      logEvent("process-skip", label + " already running")
      return false
    }
    logEvent("process-start", label + " " + command)
    process.command = ["bash", "-lc", command]
    process.running = true
    return true
  }

  function launchScreensaver() {
    root.screensaverStartedThisCycle = true
    screensaverLaunchGraceTimer.restart()
    // The one intentional divergence from upstream omarchy.idle: launch our
    // own multi-animation launcher instead of the built-in ttfx screensaver,
    // falling back to it if our launcher is missing or exits non-zero.
    runProcess(screensaverProcess, "screensaver",
      "[[ $(omarchy-shell lock isLocked 2>/dev/null) == \"true\" ]] || \""
      + root.pluginDir + "/bin/ascii-screensaver-launch\" || omarchy-launch-screensaver")
  }

  function lockSystem(reason) {
    logEvent("lock-system", reason || "requested")
    screensaverTimer.stop()
    lockTimer.stop()
    screensaverLaunchGraceTimer.stop()
    root.idledThisCycle = false
    root.screensaverStartedThisCycle = false
    root.activeBypassMonitor = root.bypassMusicInhibitor
    resetScreensaverWindows()
    runProcess(lockProcess, "lock", "omarchy-system-lock")
  }

  function startIdleCycle() {
    if (root.idledThisCycle) {
      logEvent("idle-cycle-already-running")
      return
    }

    logEvent("idle-cycle-start", "screensaver=" + root.screensaverTimeoutSeconds + " lock=" + root.lockTimeoutSeconds)
    root.idledThisCycle = true
    root.screensaverStartedThisCycle = false
    resetScreensaverWindows()

    // Set this cycle's deadlines once: a bound interval would restart a pending
    // timer from the moment config changes, locking early or late.
    if (root.screensaverEnabled) {
      if (root.screensaverDelaySeconds === 0) launchScreensaver()
      else {
        screensaverTimer.interval = root.screensaverDelaySeconds * 1000
        screensaverTimer.restart()
      }
    }

    if (root.lockEnabled) {
      if (root.lockDelaySeconds === 0) lockSystem("lock-timeout-immediate")
      else {
        lockTimer.interval = root.lockDelaySeconds * 1000
        lockTimer.restart()
      }
    }
  }

  function cancelIdleCycle(reason) {
    logEvent("idle-cycle-cancel", reason || "requested")
    screensaverTimer.stop()
    lockTimer.stop()
    screensaverLaunchGraceTimer.stop()

    if (root.idledThisCycle) runProcess(wakeProcess, "wake", "omarchy-system-wake")

    root.idledThisCycle = false
    root.screensaverStartedThisCycle = false
    root.activeBypassMonitor = root.bypassMusicInhibitor
    resetScreensaverWindows()
  }

  function resetScreensaverWindows() {
    root.screensaverWindows = ({})
    root.screensaverWindowCount = 0
  }

  function setScreensaverWindow(address, visible) {
    var next = IdleModel.screensaverWindowsAfter(root.screensaverWindows, address, visible)
    root.screensaverWindows = next.windows
    root.screensaverWindowCount = next.count
  }

  function handleScreensaverWindowOpened(address) {
    setScreensaverWindow(address, true)
    screensaverLaunchGraceTimer.stop()
  }

  function handleScreensaverWindowClosed(address) {
    setScreensaverWindow(address, false)

    if (!root.idleEnabled || !root.idledThisCycle || !root.screensaverStartedThisCycle) return
    if (root.screensaverWindowCount > 0) return

    // The user dismissed the screensaver before the lock deadline. Treat that
    // as activity and cancel the pending lock; the lock timer is only allowed
    // to fire while the screensaver remains up.
    root.cancelIdleCycle("screensaver-dismissed")
  }

  function eventParts(event, count) {
    return IdleModel.eventParts(event, count)
  }

  function refreshVisualizerMonitors() {
    if (Object.keys(root.visualizerWindows).length === 0) {
      root.visualizerMonitors = []
      return
    }
    if (!visualizerProbe.running) visualizerProbe.running = true
  }

  function handleHyprlandEvent(event) {
    var name = String(event && event.name ? event.name : "")
    if (name === "openwindow") {
      var open = eventParts(event, 4)
      var address = String(open[0] || "")
      var cls = String(open[2] || "")
      if (cls === root.screensaverClass || cls === root.viewerAppId) {
        root.handleScreensaverWindowOpened(address)
      } else if (cls === root.visualizerAppId) {
        var nextVis = Object.assign({}, root.visualizerWindows)
        nextVis[address] = true
        root.visualizerWindows = nextVis
        root.refreshVisualizerMonitors()
      }
    } else if (name === "closewindow") {
      var close = eventParts(event, 1)
      var closeAddr = String(close[0] || "")
      if (root.screensaverWindows[closeAddr]) root.handleScreensaverWindowClosed(closeAddr)
      if (root.visualizerWindows[closeAddr]) {
        var pruned = Object.assign({}, root.visualizerWindows)
        delete pruned[closeAddr]
        root.visualizerWindows = pruned
        root.refreshVisualizerMonitors()
      }
    } else if (name === "movewindow" || name === "movewindowv2" || name === "workspace" || name === "workspacev2" || name === "focusedmon" || name === "focusedmonv2") {
      if (Object.keys(root.visualizerWindows).length > 0) root.refreshVisualizerMonitors()
    }
  }

  function handleActiveSignal() {
    if (!root.idledThisCycle) return

    // Starting the screensaver can make the compositor report activity. Keep
    // the lock timer running once the screensaver exists (or during its short
    // launch grace); Hyprland window events cancel the cycle if it exits before
    // the normal lock deadline.
    if (root.screensaverStartedThisCycle && (root.screensaverWindowCount > 0 || screensaverLaunchGraceTimer.running)) {
      logEvent("idle-monitor-active", "screensaver cycle remains armed")
      return
    }

    cancelIdleCycle("activity")
  }

  readonly property bool isCurrentlyIdle: root.activeBypassMonitor
    ? musicBypassIdleMonitor.isIdle : idleMonitor.isIdle

  function handleIdleChanged() {
    logEvent("idle-monitor", root.isCurrentlyIdle ? "idle" : "active")
    if (!root.idleEnabled || !root.idleTimersEnabled) return

    if (root.isCurrentlyIdle) startIdleCycle()
    else handleActiveSignal()
  }

  function statusJson() {
    return JSON.stringify({
      enabled: root.idleEnabled,
      stayAwake: root.stayAwake,
      mediaStayAwake: root.mediaStayAwake,
      mediaPlaying: root.mediaPlaying,
      videoPlaying: root.videoPlaying,
      mediaInhibit: root.mediaInhibit,
      bypassMusicInhibitor: root.bypassMusicInhibitor,
      nowPlayingEnabled: root.nowPlayingEnabled,
      nowPlayingCorner: root.nowPlayingCorner,
      nowPlayingVisibility: root.nowPlayingVisibility,
      stayAwakeStateLoaded: root.stayAwakeStateLoaded,
      stayAwakeStatePath: root.stayAwakeStatePath,
      idle: root.isCurrentlyIdle,
      inIdleCycle: root.idledThisCycle,
      screensaverStarted: root.screensaverStartedThisCycle,
      screensaver: root.screensaverTimeoutSeconds,
      lock: root.lockTimeoutSeconds,
      screensaverDelay: root.screensaverDelaySeconds,
      lockDelay: root.lockDelaySeconds,
      screensaverWindows: root.screensaverWindowCount,
      timers: {
        screensaver: screensaverTimer.running,
        lock: lockTimer.running,
        screensaverLaunchGrace: screensaverLaunchGraceTimer.running
      },
      processes: {
        screensaver: screensaverProcess.running,
        lock: lockProcess.running,
        wake: wakeProcess.running
      },
      lastEvent: root.lastEvent,
      lastEventAt: root.lastEventAt
    })
  }

  function persistStayAwake(value) {
    var command = value
      ? "mkdir -p \"$HOME/.local/state/omarchy/indicators\" && touch \"$HOME/.local/state/omarchy/indicators/stay-awake\""
      : "rm -f \"$HOME/.local/state/omarchy/indicators/stay-awake\""

    if (stayAwakeStateWriter.running) {
      root.pendingStayAwakePersist = !!value
      root.hasPendingStayAwakePersist = true
      return
    }

    stayAwakeStateWriter.command = ["bash", "-lc", command]
    stayAwakeStateWriter.running = true
  }

  function refreshStayAwakeState() {
    if (!stayAwakeStateProbe.running) stayAwakeStateProbe.running = true
  }

  function applyStayAwake(value, persist, reason) {
    var enabled = !!value
    var changed = !root.stayAwakeStateLoaded || root.stayAwake !== enabled

    if (persist) persistStayAwake(enabled)

    root.stayAwake = enabled
    root.stayAwakeStateLoaded = true

    if (!changed) return enabled ? "disabled" : "enabled"

    logEvent("stay-awake", (enabled ? "enabled" : "disabled") + (reason ? " " + reason : ""))
    if (enabled) cancelIdleCycle("stay-awake")
    else Qt.callLater(root.handleIdleChanged)

    return enabled ? "disabled" : "enabled"
  }

  function setIdleEnabled(value) {
    return applyStayAwake(!value, true, "ipc")
  }

  onRawMediaInhibitChanged: {
    if (root.rawMediaInhibit) {
      mediaInhibitRiseTimer.restart()
    } else {
      mediaInhibitRiseTimer.stop()
      root.mediaInhibit = false
    }
  }

  onRawMusicOnlyPlayingChanged: {
    if (root.rawMusicOnlyPlaying) {
      musicOnlyFallTimer.stop()
      root.debouncedMusicOnlyPlaying = true
    } else if (root.videoPlaying || root.mediaInhibit) {
      musicOnlyFallTimer.stop()
      root.debouncedMusicOnlyPlaying = false
    } else {
      musicOnlyFallTimer.restart()
    }
  }

  onDebouncedMusicOnlyPlayingChanged: root.probeMusicInhibitors()

  onBypassMusicInhibitorChanged: {
    if (!root.idledThisCycle) root.activeBypassMonitor = root.bypassMusicInhibitor
  }

  onIdleTimersEnabledChanged: if (!idleTimersEnabled) cancelIdleCycle("idle-timers-disabled")

  onMediaInhibitChanged: {
    logEvent("media", root.mediaInhibit ? "playing: idle held off" : "stopped")
    // Media started before the screensaver appeared (the only window in
    // which it can matter): abandon this idle cycle.
    if (root.mediaInhibit && root.idledThisCycle && !root.screensaverStartedThisCycle) cancelIdleCycle("media-playing")
  }

  Timer {
    id: mediaInhibitRiseTimer
    interval: 500
    repeat: false
    onTriggered: if (root.rawMediaInhibit) root.mediaInhibit = true
  }

  Timer {
    id: musicOnlyFallTimer
    interval: 2000
    repeat: false
    onTriggered: if (!root.rawMusicOnlyPlaying) root.debouncedMusicOnlyPlaying = false
  }

  Timer {
    id: idleMonitorRearmTimer
    interval: 150
    repeat: false
  }

  Process {
    id: inhibitorProbe
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector { id: inhibitorCollector }
    onExited: function(code, status) {
      if (code !== 0 || !root.debouncedMusicOnlyPlaying) {
        root.onlyMusicInhibiting = false
        return
      }
      try {
        var clients = JSON.parse(inhibitorCollector.text)
        root.onlyMusicInhibiting = IdleModel.onlyMusicPlayersInhibiting(clients, root.playingMusicPids())
      } catch (e) {
        root.onlyMusicInhibiting = false
      }
    }
  }

  Timer {
    id: inhibitorProbeTimer
    interval: 3000
    repeat: true
    running: root.debouncedMusicOnlyPlaying
    onTriggered: root.probeMusicInhibitors()
  }

  // Two separate IdleMonitors with fixed `respectInhibitors` rather than
  // toggling `respectInhibitors` on one instance: in Quickshell 0.3.1,
  // dynamically flipping `respectInhibitors` from true to false stops idle
  // notifications from ever firing, whereas toggling `enabled` on a dedicated
  // `respectInhibitors: false` instance works reliably.
  IdleMonitor {
    id: idleMonitor
    // Disabling resets the countdown, so idle time only counts from when
    // playback stops.
    enabled: root.idleEnabled && root.idleTimersEnabled && !idleMonitorRearmTimer.running && !root.mediaInhibit && !root.activeBypassMonitor
    respectInhibitors: true
    onIsIdleChanged: {
      if (!root.activeBypassMonitor) root.handleIdleChanged()
      if (!isIdle) root.retimeIdleMonitor()
    }
  }

  IdleMonitor {
    id: musicBypassIdleMonitor
    enabled: root.idleEnabled && root.idleTimersEnabled && !idleMonitorRearmTimer.running && !root.mediaInhibit && root.activeBypassMonitor
    respectInhibitors: false
    onIsIdleChanged: {
      if (root.activeBypassMonitor) root.handleIdleChanged()
      if (!isIdle) root.retimeIdleMonitor()
    }
  }

  Timer {
    id: screensaverTimer
    repeat: false
    onTriggered: if (root.screensaverEnabled) root.launchScreensaver()
  }

  Timer {
    id: lockTimer
    repeat: false
    onTriggered: if (root.idleEnabled && root.idledThisCycle && root.lockEnabled) root.lockSystem("lock-timeout")
  }

  Timer {
    id: screensaverLaunchGraceTimer
    interval: 3000
    repeat: false
    onTriggered: {
      if (root.idleEnabled && root.idledThisCycle && root.screensaverStartedThisCycle && root.screensaverWindowCount === 0 && !root.isCurrentlyIdle) {
        root.cancelIdleCycle("screensaver-not-running")
      }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) { root.handleHyprlandEvent(event) }
  }

  Process {
    id: screensaverProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "screensaver exitCode=" + exitCode + " status=" + exitStatus) }
  }
  Process {
    id: lockProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "lock exitCode=" + exitCode + " status=" + exitStatus) }
  }
  Process {
    id: wakeProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "wake exitCode=" + exitCode + " status=" + exitStatus) }
  }

  Process {
    id: stayAwakeStateProbe
    command: ["bash", "-c", "mkdir -p \"$HOME/.local/state/omarchy/indicators\"; if [[ -f $HOME/.local/state/omarchy/indicators/stay-awake ]]; then echo yes; else echo no; fi"]
    stdout: SplitParser {
      onRead: function(line) { root.applyStayAwake(String(line).trim() === "yes", false, "state-file") }
    }
    onExited: function() { stayAwakeStateDirWatcher.reload() }
  }

  Process {
    id: stayAwakeStateWriter
    onExited: function() {
      if (root.hasPendingStayAwakePersist) {
        var pending = root.pendingStayAwakePersist
        root.hasPendingStayAwakePersist = false
        root.persistStayAwake(pending)
        return
      }

      root.refreshStayAwakeState()
    }
  }

  FileView {
    id: stayAwakeStateDirWatcher
    path: root.stayAwakeStateDir
    watchChanges: true
    printErrors: false
    onFileChanged: root.refreshStayAwakeState()
  }

  FileView {
    id: ourConfigFile
    path: ConfigPaths.userConfigPath()
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.userConfigExists = true
      root.parseOurConfig(text())
    }
    onLoadFailed: function(error) {
      root.userConfigExists = false
      bundledConfigFile.reload()
    }
    onFileChanged: reload()
  }

  FileView {
    id: bundledConfigFile
    path: ConfigPaths.bundledConfigPath(root.pluginDir)
    watchChanges: false
    printErrors: false
    onLoaded: {
      if (root.userConfigExists) return
      root.parseOurConfig(text())
    }
    onLoadFailed: function(error) { root.ourConfig = ({}) }
  }

  Process {
    id: ensureUserConfigDir
    running: false
  }

  Component.onCompleted: {
    logEvent("service-ready")
    root.mediaInhibit = root.rawMediaInhibit
    root.debouncedMusicOnlyPlaying = root.rawMusicOnlyPlaying
    root.activeBypassMonitor = root.bypassMusicInhibitor
    retimeIdleMonitor()
    root.probeMusicInhibitors()
    refreshStayAwakeState()
    if (!visualizerProbe.running) visualizerProbe.running = true
    var userConfigDir = ConfigPaths.userConfigPath().replace(/\/[^/]+$/, "")
    ensureUserConfigDir.command = ["mkdir", "-p", userConfigDir]
    ensureUserConfigDir.running = true
  }

  Process {
    id: visualizerProbe
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector { id: visualizerCollector }
    onExited: function(code, status) {
      if (code !== 0) return
      try {
        var clients = JSON.parse(visualizerCollector.text)
        var monitors = Hyprland.monitors.values || []
        var idToMonitor = {}
        for (var m = 0; m < monitors.length; m++) {
          if (monitors[m]) idToMonitor[monitors[m].id] = monitors[m]
        }
        var activeNames = []
        var liveAddrs = {}
        for (var i = 0; i < clients.length; i++) {
          var c = clients[i]
          if (!c || c.class !== root.visualizerAppId) continue
          var addr = String(c.address || "").replace(/^0x/, "")
          if (addr) liveAddrs[addr] = true
          if (c.hidden) continue
          var mon = idToMonitor[c.monitor]
          if (!mon || !mon.name) continue
          var activeWsId = mon.activeWorkspace ? mon.activeWorkspace.id : null
          var winWsId = c.workspace ? c.workspace.id : null
          if (activeWsId !== null && winWsId !== null && activeWsId !== winWsId) continue
          if (activeNames.indexOf(mon.name) === -1) activeNames.push(mon.name)
        }
        root.visualizerWindows = liveAddrs
        root.visualizerMonitors = activeNames
      } catch (e) {
        root.visualizerMonitors = []
      }
    }
  }

  NowPlayingOverlay {
    id: nowPlayingOverlay
    screensaverActive: root.screensaverWindowCount > 0
    visualizerMonitors: root.visualizerMonitors
    enabled: root.nowPlayingEnabled
    corner: root.nowPlayingCorner
    visibilityMode: root.nowPlayingVisibility
    isVideoPlayerFn: function(p) { return root.isVideoPlayer(p) }
  }

  IpcHandler {
    target: "idle"

    function status(): string {
      return root.statusJson()
    }

    function debug(): string {
      return root.statusJson()
    }

    function enable(): string {
      return root.setIdleEnabled(true)
    }

    function disable(): string {
      return root.setIdleEnabled(false)
    }

    function toggle(): string {
      return root.setIdleEnabled(!root.idleEnabled)
    }
  }
}
