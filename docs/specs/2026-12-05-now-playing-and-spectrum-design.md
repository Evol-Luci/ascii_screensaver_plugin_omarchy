# Design Spec — Now Playing Overlay & Built-in `spectrum` Audio Visualizer

- **Date:** 2026-12-05
- **Branch:** `nightly`
- **Status:** In Progress

## 1. Now Playing Over the Screensaver

### Architecture
- Native Quickshell layer-shell overlay (`NowPlayingOverlay.qml`), hosted by `Service.qml`.
- Renders one click-through `PanelWindow` per output (`Variants { model: Quickshell.screens }`) with:
  - `WlrLayershell.namespace: "ascii-screensaver-now-playing"`
  - `WlrLayershell.layer: WlrLayer.Overlay`
  - `WlrLayershell.keyboardFocus: WlrKeyboardFocus.None`
  - `exclusionMode: ExclusionMode.Ignore`
  - `mask: Region {}` (100% click-through so pointer motion/clicks reach the screensaver dismiss shield).
- Reads `Quickshell.Services.Mpris` directly while `screensaverWindowCount > 0`, leaving `system/viewer.html` sandboxed and network-isolated.

### Placement & Visibility
- Shown on every monitor while the screensaver is active.
- Configurable on the General page:
  - `nowPlayingEnabled`: `true` (default) | `false`
  - `nowPlayingCorner`: `"bottom-left"` (default) | `"bottom-right"` | `"top-left"` | `"top-right"`
    - When set to `"bottom-right"`, waits out the viewer's initial 6.5 s credits popup so the two cards never overlap.
  - `nowPlayingVisibility`: `"dim"` (default) | `"autohide"` | `"always"`
    - `dim`: full opacity for 5 s on screensaver start, track change, or play/pause state change, then dims to `0.35`.
    - `autohide`: full opacity for 6 s on trigger, then fades to `0`.
    - `always`: stays at full opacity while playing.
- **Paused / stopped:** On pause while the screensaver is up, displays the paused state briefly (~5 s) as media-key feedback, then fades out until playback resumes. Hides immediately when stopped or when no player exists.

### Visual Style & Album Art
- Matches the active Omarchy theme (`Commons.Color.*`, `Style.font.*`, Qt 6.12 qualified).
- Display-only: album art (56×56, `sourceSize: Qt.size(128, 128)`), elided track title, artist, play/pause indicator, progress bar, and elapsed/total time.
- `NowPlayingModel.sanitizeArtUrl()` accepts only `file://` (no `..`/control chars) and `https://` (no userinfo/control chars), rejecting `http://` and all other schemes, with a themed Nerd Font music icon fallback.

### Media Keys
- `system/viewer.js` ignores `MediaPlayPause`, `MediaPlay`, `MediaPause`, `MediaTrackNext`, `MediaTrackPrevious`, `MediaStop`, `AudioVolumeUp`, `AudioVolumeDown`, `AudioVolumeMute`, and `XF86Audio*` keys in its `keydown` dismiss handler.
- `Service.qml` keeps the screensaver cycle armed while `screensaverWindowCount > 0`.

## 2. Built-in `spectrum` ASCII Audio Visualizer

### Animation & Parameters
- New built-in animation at `animations/spectrum/index.html`, registered in `params.schema.json`, `screensaver-config.json`, and `ParamMeta.js`.
- Title: **Spectrum** (`id: spectrum`).
- Parameters:
  - `style`: `random` (default) | `bars` | `mirror` | `wave` | `radial`
  - `palette`: `neon` | `emerald` | `amber` | `sunset` | `ocean` | `mono`
  - `speed`: `0.2`–`4` (default `1`) — smoothing / response speed
  - `sensitivity`: `0.3`–`3` (default `1.2`) — gain / amplitude multiplier
  - `bars`: `16`–`64` (default `32`, integer) — frequency band count
  - `peaks`: `0`–`1` (default `0.7`) — peak-hold persistence

### Audio-Triggered Selection
- Config key: `spectrumAudioMode` = `"rotation"` (default) | `"always"`.
- Exposed in **both** Spectrum's animation page (`AnimationDetail.qml`) and the General page (`GeneralDetail.qml`, right next to **Stay awake while playing**).
- Never selected automatically when silent, and never selected when disabled (`enabled === false`) or uninstalled (`removedBuiltins`).
- Audio detection runs in `bin/ascii-screensaver-launch` strictly **after** `Service.qml` has fired the idle screensaver trigger (so `mediaStayAwake: "video"` continues blocking screensavers during YouTube/Netflix/Prime/etc.).
- Counts audio as playing when either MPRIS reports `mediaPlaying` or PipeWire (`pactl list sink-inputs`) reports an uncorked (`Corked: no`) audio stream.

### Live Audio Feed (Stock Omarchy, Zero Extra Dependencies)
- `bin/ascii-screensaver-audio-feed` captures mono 16-bit 44.1 kHz PCM from `@DEFAULT_MONITOR@` using stock `parec` (fallback: `pw-cat --record`) and computes 32 log-spaced FFT bands in pure Python 3 stdlib, atomically writing `$XDG_RUNTIME_DIR/ascii-screensaver/audio-state.js` (`window.__audioUpdate(...)`) at ~30 fps.
- `system/viewer.js` polls the validated `audioState` JSONP file when `audioState` is passed and forwards `{ type: 'audio', ... }` to the sandboxed iframe via `postMessage`.
- When silent (e.g. during settings Preview with no audio playing), `spectrum` smoothly animates with a synthetic demo beat and switches seamlessly to live audio when sound plays.
- Owned by `bin/ascii-screensaver-cmd` during fullscreen playback and by `LivePreview.qml` during panel preview of `spectrum`.
