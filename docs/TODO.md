# ASCII Screensaver — Roadmap

> Started 2026-09-20; updated 2026-12-29 (v2.0.0). §1–§6 are complete and kept
> as a record of what shipped.

---

## 1. User-Authored Animations + Install/Uninstall ✅

**Status: DONE.** Every animation — built-in or installed — has an **Uninstall**
button on its page. Uninstalling a built-in hides it (`removedBuiltins` in the
config); installing it again from the Marketplace un-hides it. Uninstalling a
Marketplace animation deletes its folder. User animations live in
`~/.config/omarchy/ascii-screensaver/animations/<id>/` (an `index.html`, a
`manifest.json`, a preview); the panel discovers them on disk
(`UserAnimationLoader.qml`) and builds their settings from the manifest's
`params`. The authoring format is documented in the README ("Building Your Own
Animation") and the animations repo's `CONTRIBUTING.md`.

Decisions: user animations live outside the plugin checkout, so plugin updates
never touch them; uninstall deletes files immediately (after the config write
settles — see AGENTS.md "Config self-reload race").

---

## 2. Animations Marketplace ✅

**Status: DONE.** A single monorepo,
[ascii-screensaver-animations](https://github.com/Evol-Luci/ascii-screensaver-animations),
holds every animation (the 30 built-ins mirrored, plus Marketplace-only ones),
each with its preview in its own folder. On merge, a bot regenerates
`index.json` and the README gallery. The panel's **Marketplace** tab fetches
`index.json` on demand and installs with one click.

Trust model: submissions are open, but every PR is gated by CI — the validator
(run from the base branch, so a PR can't edit it) checks the manifest and
`index.html`, and a live render in a headless browser posts a frame next to the
submitted preview — and a maintainer reviews before merging. Independently,
animations run sandboxed with no network (see THIRD_PARTY_NOTICES.md).

Still open: no offline cache — the tab needs a network connection to browse.

---

## 3. Config Sanitization ✅

**Status: DONE (updated 2026-12-29 for v2.0.0).** The bundled
`screensaver-config.json` ships neutral defaults: 15 curated built-in
animations (14 v2.0.0 overhauls + `spectrum`) all enabled at equal weight `5`,
with no personal timing — so the General page falls back to Omarchy's idle
settings until you set your own.

---

## 4. Now Playing Over the Screensaver ✅

> Captured: 2026-09-26; design finalized: 2026-12-05 (`docs/specs/2026-12-05-now-playing-and-spectrum-design.md`); shipped in v2.0.0.

**Status: DONE.** Native Omarchy-themed Quickshell layer-shell overlay
(`NowPlayingOverlay.qml` + `NowPlayingModel.js`) hosted by `Service.qml`.

- Shown on every screensaver monitor and on monitors hosting the standalone Spectrum visualizer.
- Corner configurable on General page (`bottom-left` default, `bottom-right`, `top-left`, `top-right`).
- General-page enable toggle + visibility mode (`dim` default after 5 s, `autohide` after 6 s, `always`).
- Display-only (`mask: Region {}`, no keyboard focus), showing album art (`file://` and `https://` only + icon fallback), track title, artist, progress bar, and play/pause status.
- Paused state shows briefly (~5 s) then fades out until resumed; stopped hides immediately.
- `viewer.js` ignores media and volume keys in its dismiss handler.

---

## 5. Built-in `spectrum` ASCII Audio Visualizer ✅

> Designed: 2026-12-05 (`docs/specs/2026-12-05-now-playing-and-spectrum-design.md`); shipped in v2.0.0.

**Status: DONE.** Built-in music/audio visualizer (`animations/spectrum/index.html`)
with styles `random` (synced across monitors via `startAt` seed), `bars`,
`mirror`, `wave`, and `radial`, driven by stock PipeWire output-monitor capture
(`parec -d @DEFAULT_MONITOR@` only — never microphone) + stdlib Python FFT via
per-consumer owner-only JSONP → `postMessage` into the sandboxed viewer iframe
(with synthetic demo fallback during silent preview).

- Two audio-trigger modes (exposed on both Spectrum's page and General page):
  - **Rotation when audio plays** (default): joins the weighted random pool when audio is playing.
  - **Always when audio plays**: plays Spectrum whenever audio is playing at screensaver launch.
- Never picked automatically when silent; strictly downstream of `mediaStayAwake` so video
  playback still holds off the screensaver.

---

## 6. v2.0.0 Polish, Interactivity & Safety ✅

**Status: DONE (2026-12-29).**

- **Stereo PipeWire audio feed** (`bin/ascii-screensaver-audio-feed`): upgraded to stereo RMS & peak levels (`levelL`, `levelR`, `peakL`, `peakR`) alongside the 32-band FFT, strictly scoped to `@DEFAULT_MONITOR@` via `parec` (no microphone fallback) and owner-only atomic temp files.
- **Bar quick-launch menu & standalone visualizer** (`Widget.qml`, `system/visualizer.html`, `bin/ascii-screensaver-visualizer`): left-click opens settings; right-click offers **Screensaver (All screens)** or **Visualizer (This screen only · Esc to close)**.
- **Interactive Play Mode** (`system/viewer.js`, `bin/ascii-screensaver-cmd`): `I`-key toggle allowlisted to verified interactive animations (`ant_farm`, `magnetic_filings`, `origami`, `sonar`, `sumi_e`) with `Esc` / `×` returning focus cleanly to the viewer.
- **Inline sidebar weight controls & sorting** (`SidebarRow.qml`, `ConfigMigration.js`, `Panel.qml`): `− N +` steppers right in the sidebar, sorted descending by weight with `spectrum` pinned at the bottom.
- **Atomic Marketplace updates & user-initiated legacy restore** (`MarketplaceTab.qml`, `WelcomePane.qml`, `Panel.qml`): staged installs/updates with rollback on failure, preserving existing `enabled`/weight settings on updates, and a one-click **Restore from Marketplace** banner replacing any background startup downloads.
- **Upstream `omarchy.idle` `timeout=0` parity & inhibitor hardening** (`Service.qml`, `IdleModel.js`): debounced track-change handling, mid-cycle monitor freeze, and conservative browser-PID matching so unrelated browser windows stay respected.

---

## Related Files

- `README.md` — user guide, including "Building Your Own Animation"
- [animations repo `CONTRIBUTING.md`](https://github.com/Evol-Luci/ascii-screensaver-animations/blob/main/CONTRIBUTING.md) — full authoring and submission rules
- `AGENTS.md` — architecture notes and debugging lessons for anyone working on the code
- `docs/specs/`, `docs/plans/`, `docs/superpowers/` — design specs and implementation plans
- `MIGRATION.md` — moving from the old AUR package / `install.sh`
