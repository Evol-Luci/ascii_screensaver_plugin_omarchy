function secondsFromConfig(value, fallback) {
  var n = Number(value)
  if (!isFinite(n) || n < 0) return fallback
  return Math.floor(n)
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

function extractMprisPid(dbusName) {
  var m = String(dbusName || "").match(/\.instance(\d+)$/)
  return m ? Number(m[1]) : 0
}

// True when at least one Hyprland window holds a Wayland idle inhibitor
// (`inhibitingIdle === true`) and *every* such window belongs to a currently
// playing music player (matched by MPRIS instance PID or known music app/PWA
// window class). If any non-music window (game, video player, call, etc.)
// inhibits idle, returns false so its inhibitor stays respected.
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
    var isMusic = (cpid > 0 && pidSet[cpid] === true) || MUSIC_CLASS_PATTERN.test(cls)
    if (!isMusic) return false
  }
  return inhibitingCount > 0
}

if (typeof module !== "undefined") {
  module.exports = {
    secondsFromConfig: secondsFromConfig,
    eventParts: eventParts,
    screensaverWindowsAfter: screensaverWindowsAfter,
    extractMprisPid: extractMprisPid,
    onlyMusicPlayersInhibiting: onlyMusicPlayersInhibiting
  }
}
