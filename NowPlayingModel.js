// Pure state and validation helpers for NowPlayingOverlay.qml.
//
// Keep this file plain JS with no QML imports: tests/now-playing-model.test.js
// requires it directly under Node.

var VALID_CORNERS = ["bottom-left", "bottom-right", "top-left", "top-right"];
var VALID_VISIBILITY = ["dim", "autohide", "always"];
var DIM_OPACITY = 0.35;

function normalizeCorner(value) {
  if (typeof value === "string" && VALID_CORNERS.indexOf(value) !== -1) return value;
  return "bottom-left";
}

function normalizeVisibility(value) {
  if (typeof value === "string" && VALID_VISIBILITY.indexOf(value) !== -1) return value;
  return "dim";
}

// Validates an MPRIS trackArtUrl before handing it to QtQuick Image.
// Allows local file:// paths (no traversal, no control characters) and
// https:// URLs (plain host, no userinfo/control chars/whitespace). Rejects
// http://, data:, javascript:, and anything malformed.
function sanitizeArtUrl(url) {
  if (typeof url !== "string") return "";
  var trimmed = url.trim();
  if (trimmed.length === 0 || trimmed.length > 2048) return "";
  if (/[\u0000-\u001f\u007f]/.test(trimmed)) return "";
  if (trimmed.indexOf("file:///") === 0) {
    if (trimmed.indexOf("..") !== -1) return "";
    return trimmed;
  }
  if (trimmed.indexOf("https://") === 0) {
    if (/\s/.test(trimmed)) return "";
    var match = trimmed.match(/^https:\/\/([^\/?#]+)(?:[\/?#]|$)/);
    if (!match) return "";
    var authority = match[1];
    // Reject userinfo (@) and invalid authority characters; allow host[:port].
    if (!/^[A-Za-z0-9.-]+(?::[0-9]{1,5})?$/.test(authority)) return "";
    return trimmed;
  }
  return "";
}

// Formats a duration in seconds as m:ss (or h:mm:ss when >= 1 hour).
function formatTime(seconds) {
  if (typeof seconds !== "number" || !isFinite(seconds) || seconds < 0) return "";
  var total = Math.floor(seconds);
  var hrs = Math.floor(total / 3600);
  var mins = Math.floor((total % 3600) / 60);
  var secs = total % 60;
  var pad2 = function (n) { return n < 10 ? "0" + n : String(n); };
  if (hrs > 0) return hrs + ":" + pad2(mins) + ":" + pad2(secs);
  return mins + ":" + pad2(secs);
}

// Clamped [0, 1] progress ratio, or 0 when track length is unknown/zero.
function progressRatio(positionSec, lengthSec) {
  if (typeof positionSec !== "number" || !isFinite(positionSec) || positionSec < 0) return 0;
  if (typeof lengthSec !== "number" || !isFinite(lengthSec) || lengthSec <= 0) return 0;
  var r = positionSec / lengthSec;
  if (r < 0) return 0;
  if (r > 1) return 1;
  return r;
}

// Stable fingerprint for detecting track changes so the card wakes back to
// full brightness when the track advances.
function trackKey(player) {
  if (!player) return "";
  var title = String(player.trackTitle || "").trim();
  var artist = String(player.trackArtist || "").trim();
  var album = String(player.trackAlbum || "").trim();
  var art = String(player.trackArtUrl || "").trim();
  if (!title && !artist && !album) return "";
  return title + "\u0000" + artist + "\u0000" + album + "\u0000" + art;
}

// Picks which MPRIS player to display:
//   1. First playing non-video (music) player.
//   2. Else first playing player (e.g. when mediaStayAwake === "off").
//   3. Else the previously active player (matched by dbusName or identity)
//      if it is currently paused (so the brief paused confirmation can show).
//   4. Else null.
function selectPlayer(players, isVideoFn, lastPlayerId) {
  if (!players || players.length === 0) return null;
  var firstPlaying = null;
  var pausedMatch = null;
  for (var i = 0; i < players.length; i++) {
    var p = players[i];
    if (!p) continue;
    if (p.isPlaying) {
      if (!firstPlaying) firstPlaying = p;
      if (typeof isVideoFn !== "function" || !isVideoFn(p)) return p;
    } else if (lastPlayerId && !pausedMatch) {
      var pid = String(p.dbusName || p.identity || "");
      // MprisPlaybackState.Paused === 2 (or string "Paused" in mocks).
      var isPaused = p.playbackState === 2 || p.playbackState === "Paused";
      if (pid === lastPlayerId && isPaused) pausedMatch = p;
    }
  }
  if (firstPlaying) return firstPlaying;
  return pausedMatch;
}

// Target card opacity given current lifecycle state:
//   - 0 when disabled, screensaver inactive, no track, credits delay active,
//     or stopped/paused past the pause confirmation window.
//   - 1 during the bright phase (start, track change, play/pause feedback) or
//     when visibility === "always" while playing.
//   - DIM_OPACITY (0.35) when playing in "dim" mode after the bright phase.
//   - 0 when playing in "autohide" mode after the bright phase.
function cardOpacity(state) {
  if (!state || !state.enabled || !state.screensaverActive || !state.hasTrack) return 0;
  if (state.creditsDelayActive) return 0;
  if (state.isPlaying) {
    var vis = normalizeVisibility(state.visibility);
    if (vis === "always") return 1.0;
    if (state.brightPhase) return 1.0;
    if (vis === "autohide") return 0.0;
    return DIM_OPACITY;
  }
  if (state.pausedConfirming) return 1.0;
  return 0.0;
}

if (typeof module !== "undefined") {
  module.exports = {
    VALID_CORNERS: VALID_CORNERS,
    VALID_VISIBILITY: VALID_VISIBILITY,
    DIM_OPACITY: DIM_OPACITY,
    normalizeCorner: normalizeCorner,
    normalizeVisibility: normalizeVisibility,
    sanitizeArtUrl: sanitizeArtUrl,
    formatTime: formatTime,
    progressRatio: progressRatio,
    trackKey: trackKey,
    selectPlayer: selectPlayer,
    cardOpacity: cardOpacity
  };
}
