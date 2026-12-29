// Unit tests for IdleModel.js — run with: node tests/idle-model.test.js

const M = require("../IdleModel.js");

let passed = 0;
let failed = 0;

function check(label, got, want) {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (ok) { passed++; } else {
    failed++;
    console.log(`FAIL ${label}\n  got:  ${JSON.stringify(got)}\n  want: ${JSON.stringify(want)}`);
  }
}

check("extractMprisPid from chrome instance",
  M.extractMprisPid("org.mpris.MediaPlayer2.chromium.instance1127157"), 1127157);
check("extractMprisPid without instance suffix",
  M.extractMprisPid("org.mpris.MediaPlayer2.spotify"), 0);

check("firstIdleTimeout ignores disabled screensaver (0)",
  M.firstIdleTimeout(0, 300), 300);
check("firstIdleTimeout ignores disabled lock (0)",
  M.firstIdleTimeout(150, 0), 150);
check("firstIdleTimeout returns 0 when both disabled",
  M.firstIdleTimeout(0, 0), 0);
check("firstIdleTimeout picks smaller non-zero timeout",
  M.firstIdleTimeout(150, 300), 150);
check("delayAfterFirstIdle returns 0 for disabled timeout",
  M.delayAfterFirstIdle(0, 150), 0);
check("delayAfterFirstIdle returns difference for active timeout",
  M.delayAfterFirstIdle(300, 150), 150);

check("no inhibiting clients -> false",
  M.onlyMusicPlayersInhibiting([{ pid: 100, class: "chrome-tidal.com__-Default", inhibitingIdle: false }], [100]),
  false);

check("Tidal PWA matching MPRIS PID -> true",
  M.onlyMusicPlayersInhibiting([{ pid: 1127157, class: "chrome-tidal.com__-Default", inhibitingIdle: true }], [1127157]),
  true);

check("YouTube Music PWA -> true",
  M.onlyMusicPlayersInhibiting([{ pid: 1127157, class: "chrome-music.youtube.com__-Default", inhibitingIdle: true }], []),
  true);

check("regular Chrome window matching music MPRIS PID -> false (shared browser PID)",
  M.onlyMusicPlayersInhibiting([{ pid: 1127157, class: "google-chrome", inhibitingIdle: true }], [1127157]),
  false);

check("non-browser music app matching MPRIS PID -> true",
  M.onlyMusicPlayersInhibiting([{ pid: 5555, class: "my-custom-player", inhibitingIdle: true }], [5555]),
  true);

check("Tidal PWA + fullscreen game both inhibiting -> false (respect game!)",
  M.onlyMusicPlayersInhibiting([
    { pid: 1127157, class: "chrome-tidal.com__-Default", inhibitingIdle: true },
    { pid: 2222, class: "steam_app_1091500", inhibitingIdle: true }
  ], [1127157]),
  false);

check("non-music Chrome video window with different PID -> false",
  M.onlyMusicPlayersInhibiting([{ pid: 9999, class: "google-chrome", inhibitingIdle: true }], [1127157]),
  false);

check("Spotify desktop app matched by class even without instance PID -> true",
  M.onlyMusicPlayersInhibiting([{ pid: 4444, class: "Spotify", inhibitingIdle: true }], []),
  true);

console.log(`PASS — ${passed}/${passed + failed} checks passed`);
process.exit(failed === 0 ? 0 : 1);
