// Unit tests for NowPlayingModel.js — run with: node tests/now-playing-model.test.js

const M = require("../NowPlayingModel.js");

let passed = 0;
let failed = 0;

function check(label, got, want) {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (ok) { passed++; } else {
    failed++;
    console.log(`FAIL ${label}\n  got:  ${JSON.stringify(got)}\n  want: ${JSON.stringify(want)}`);
  }
}

// --- corner & visibility normalization -----------------------------------

check("valid corner bottom-left", M.normalizeCorner("bottom-left"), "bottom-left");
check("valid corner top-right", M.normalizeCorner("top-right"), "top-right");
check("invalid corner defaults to bottom-left", M.normalizeCorner("center"), "bottom-left");
check("undefined corner defaults to bottom-left", M.normalizeCorner(undefined), "bottom-left");

check("valid visibility dim", M.normalizeVisibility("dim"), "dim");
check("valid visibility autohide", M.normalizeVisibility("autohide"), "autohide");
check("valid visibility always", M.normalizeVisibility("always"), "always");
check("invalid visibility defaults to dim", M.normalizeVisibility("off"), "dim");

// --- sanitizeArtUrl ------------------------------------------------------

check("local file art url allowed",
  M.sanitizeArtUrl("file:///home/user/.cache/spotify/art.jpg"),
  "file:///home/user/.cache/spotify/art.jpg");
check("local file with spaces allowed",
  M.sanitizeArtUrl("file:///tmp/my album/cover.png"),
  "file:///tmp/my album/cover.png");
check("local file traversal rejected",
  M.sanitizeArtUrl("file:///tmp/../etc/passwd"), "");
check("https art url allowed",
  M.sanitizeArtUrl("https://i.scdn.co/image/ab67616d0000b2731234"),
  "https://i.scdn.co/image/ab67616d0000b2731234");
check("http art url rejected",
  M.sanitizeArtUrl("http://i.scdn.co/image/abc.jpg"), "");
check("data uri rejected",
  M.sanitizeArtUrl("data:image/png;base64,AAAA"), "");
check("javascript uri rejected",
  M.sanitizeArtUrl("javascript:alert(1)"), "");
check("https userinfo smuggling rejected",
  M.sanitizeArtUrl("https://good.com@evil.com/x.png"), "");
check("control char rejected",
  M.sanitizeArtUrl("https://i.scdn.co/a\nb.png"), "");
check("empty url returns empty", M.sanitizeArtUrl(""), "");
check("non-string returns empty", M.sanitizeArtUrl(null), "");

// --- formatTime & progressRatio ------------------------------------------

check("format 0s", M.formatTime(0), "0:00");
check("format 65s", M.formatTime(65), "1:05");
check("format 3661s", M.formatTime(3661), "1:01:01");
check("format negative returns empty", M.formatTime(-5), "");
check("format NaN returns empty", M.formatTime(NaN), "");

check("progress half", M.progressRatio(90, 180), 0.5);
check("progress clamps above 1", M.progressRatio(200, 180), 1);
check("progress zero length returns 0", M.progressRatio(10, 0), 0);
check("progress negative returns 0", M.progressRatio(-1, 100), 0);

// --- selectPlayer --------------------------------------------------------

const musicPlayer = { dbusName: "org.mpris.MediaPlayer2.spotify", isPlaying: true, playbackState: 1, trackTitle: "Song A" };
const videoPlayer = { dbusName: "org.mpris.MediaPlayer2.mpv", isPlaying: true, playbackState: 1, trackTitle: "Movie" };
const pausedMusic = { dbusName: "org.mpris.MediaPlayer2.spotify", isPlaying: false, playbackState: 2, trackTitle: "Song A" };
const stoppedMusic = { dbusName: "org.mpris.MediaPlayer2.spotify", isPlaying: false, playbackState: 0, trackTitle: "Song A" };
const isVideo = (p) => p.dbusName.indexOf("mpv") !== -1;

check("prefers playing music over playing video",
  M.selectPlayer([videoPlayer, musicPlayer], isVideo, "").dbusName,
  "org.mpris.MediaPlayer2.spotify");
check("falls back to playing video when only video playing",
  M.selectPlayer([videoPlayer], isVideo, "").dbusName,
  "org.mpris.MediaPlayer2.mpv");
check("keeps paused last player for pause confirmation",
  M.selectPlayer([pausedMusic], isVideo, "org.mpris.MediaPlayer2.spotify").dbusName,
  "org.mpris.MediaPlayer2.spotify");
check("ignores paused player that wasn't the active player",
  M.selectPlayer([pausedMusic], isVideo, "org.mpris.MediaPlayer2.other"),
  null);
check("ignores stopped player",
  M.selectPlayer([stoppedMusic], isVideo, "org.mpris.MediaPlayer2.spotify"),
  null);

// --- cardOpacity ---------------------------------------------------------

const base = {
  enabled: true,
  screensaverActive: true,
  hasTrack: true,
  creditsDelayActive: false,
  isPlaying: true,
  pausedConfirming: false,
  brightPhase: true,
  visibility: "dim"
};

check("bright phase in dim mode -> 1.0", M.cardOpacity(base), 1.0);
check("after bright phase in dim mode -> 0.35",
  M.cardOpacity(Object.assign({}, base, { brightPhase: false })), M.DIM_OPACITY);
check("after bright phase in autohide mode -> 0.0",
  M.cardOpacity(Object.assign({}, base, { brightPhase: false, visibility: "autohide" })), 0.0);
check("after bright phase in always mode -> 1.0",
  M.cardOpacity(Object.assign({}, base, { brightPhase: false, visibility: "always" })), 1.0);
check("credits delay hides card",
  M.cardOpacity(Object.assign({}, base, { creditsDelayActive: true })), 0);
check("paused during confirmation window -> 1.0",
  M.cardOpacity(Object.assign({}, base, { isPlaying: false, pausedConfirming: true, brightPhase: false })), 1.0);
check("paused after confirmation window -> 0.0",
  M.cardOpacity(Object.assign({}, base, { isPlaying: false, pausedConfirming: false })), 0.0);
check("disabled -> 0",
  M.cardOpacity(Object.assign({}, base, { enabled: false })), 0);
check("screensaver inactive -> 0",
  M.cardOpacity(Object.assign({}, base, { screensaverActive: false })), 0);

console.log(`PASS — ${passed}/${passed + failed} checks passed`);
process.exit(failed === 0 ? 0 : 1);
