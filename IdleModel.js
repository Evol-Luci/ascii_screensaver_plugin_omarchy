function secondsFromConfig(value, fallback) {
  var n = Number(value)
  if (!isFinite(n) || n < 0) return fallback
  return Math.floor(n)
}

// 0 means the action is disabled, not "fire immediately". min(0, 300) would
// otherwise make IdleMonitor report idle as soon as an inhibitor is released.
function firstIdleTimeout(screensaverSeconds, lockSeconds) {
  var times = []
  if (screensaverSeconds > 0) times.push(screensaverSeconds)
  if (lockSeconds > 0) times.push(lockSeconds)
  if (times.length === 0) return 0
  var min = times[0]
  for (var i = 1; i < times.length; i++) {
    if (times[i] < min) min = times[i]
  }
  return min
}

function delayAfterFirstIdle(timeoutSeconds, firstIdleSeconds) {
  if (!(timeoutSeconds > 0)) return 0
  var delay = timeoutSeconds - firstIdleSeconds
  return delay > 0 ? delay : 0
}

function eventParts(event, count) {
  try {
    if (event && event.parse) return event.parse(count)
  } catch (error) {
  }
  return String(event && event.data ? event.data : "").split(",")
}

function screensaverWindowsAfter(windows, address, visible) {
  var key = String(address || "")
  if (!key) {
    var current = windows || {}
    var existingCount = 0
    for (var currentKey in current) {
      if (current[currentKey]) existingCount++
    }
    return { windows: current, count: existingCount }
  }

  var next = {}
  var count = 0
  for (var existing in windows || {}) {
    if (existing !== key && windows[existing]) {
      next[existing] = true
      count++
    }
  }

  if (visible) {
    next[key] = true
    count++
  }

  return {
    windows: next,
    count: count
  }
}

var MUSIC_CLASS_PATTERN = /tidal|spotify|music\.youtube|soundcloud|bandcamp|deezer|qobuz|music\.apple|plexamp|cider|amberol|rhythmbox|lollypop|strawberry|elisa|clementine|audacious|deadbeef|quodlibet|tauon|cantata|g4music|gapless|euphonica|feishin|sonixd|supersonic|ncspot/i
var BROWSER_CLASS_PATTERN = /chrom|firefox|brave|vivaldi|edge|opera|zen|librewolf|floorp|epiphany/i

function extractMprisPid(dbusName) {
  var m = String(dbusName || "").match(/\.instance(\d+)$/)
  return m ? Number(m[1]) : 0
}

// True when at least one Hyprland window holds a Wayland idle inhibitor
// (`inhibitingIdle === true`) and *every* such window belongs to a currently
// playing music player (matched by known music app/PWA window class, or by
// MPRIS instance PID for non-browser processes). Generic multi-tab browser
// windows are never matched by PID alone because unrelated tabs/windows (such
// as video calls or presentations) share the same browser PID.
function onlyMusicPlayersInhibiting(clients, musicPlayerPids) {
  if (!clients || !clients.length) return false
  var pidSet = {}
  if (musicPlayerPids) {
    for (var i = 0; i < musicPlayerPids.length; i++) {
      var p = Number(musicPlayerPids[i])
      if (p > 0) pidSet[p] = true
    }
  }
  var inhibitingCount = 0
  for (var j = 0; j < clients.length; j++) {
    var c = clients[j]
    if (!c || !c.inhibitingIdle) continue
    inhibitingCount++
    var cpid = Number(c.pid || 0)
    var cls = String(c["class"] || "")
    var isMusicClass = MUSIC_CLASS_PATTERN.test(cls)
    var isBrowser = BROWSER_CLASS_PATTERN.test(cls)
    var isMusic = isMusicClass || (!isBrowser && cpid > 0 && pidSet[cpid] === true)
    if (!isMusic) return false
  }
  return inhibitingCount > 0
}

if (typeof module !== "undefined") {
  module.exports = {
    secondsFromConfig: secondsFromConfig,
    firstIdleTimeout: firstIdleTimeout,
    delayAfterFirstIdle: delayAfterFirstIdle,
    eventParts: eventParts,
    screensaverWindowsAfter: screensaverWindowsAfter,
    extractMprisPid: extractMprisPid,
    onlyMusicPlayersInhibiting: onlyMusicPlayersInhibiting
  }
}
