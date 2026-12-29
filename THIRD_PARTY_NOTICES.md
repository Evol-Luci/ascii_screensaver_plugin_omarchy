# Third-Party Notices

This project is licensed under GPL-3.0 (see `LICENSE`).

## Runtime dependencies (external tools)

Not bundled — must be present on the system for full plugin functionality:

- [`chromium`](https://www.chromium.org/) or Google Chrome (`google-chrome-stable`
  / `google-chrome`, provided by stock Omarchy) — renders each animation in a
  fullscreen app window, the standalone Spectrum visualizer, and the settings
  panel's live preview
- [`jq`](https://jqlang.org/) — reads `screensaver-config.json` and animation
  manifests
- [`socat`](http://www.dest-unreach.org/socat/) — synchronizes multi-monitor
  launch timing over Hyprland's event socket
- [`python3`](https://www.python.org/) — computes 32-band log-spaced FFT and
  stereo RMS/peak levels using only the standard library (no third-party Python
  packages required)
- `parec` (PipeWire / PulseAudio client utilities) — captures stereo PCM
  strictly from `@DEFAULT_MONITOR@` (system audio **output** monitor only; never
  falls back to microphone or input devices) while an allowlisted
  audio-reactive animation is running or being previewed
- `pactl` (PipeWire / PulseAudio client utilities) — detects whether an active,
  unmuted audio output stream is playing before auto-selecting `spectrum`
- [`curl`](https://curl.se/) — fetches the Marketplace catalog and animations
  you explicitly choose to install, update, or restore over HTTPS
- `wl-copy` *(optional, `wl-clipboard`)* — backs the copy-snippet buttons on
  the General settings page

## Audio capture & privacy

`bin/ascii-screensaver-audio-feed` runs **only** while an allowlisted
audio-reactive animation (`spectrum`, `reel_to_reel`, `seismograph`,
`lava_lamp`, `pulsar`, `sonar`) is active or being previewed in the settings
panel. It captures solely from `@DEFAULT_MONITOR@` via `parec` (the playback
output monitor — never a microphone or input source), computes numeric level
and spectrum bands in memory, and writes them atomically to an owner-only
(`0700` dir, `0600` file) JSONP file inside `$XDG_RUNTIME_DIR/ascii-screensaver/`.
No audio samples are recorded to disk or transmitted over the network. If
`parec` is unavailable, animations smoothly fall back to a synthetic demo
animation.

## Network access

- **No automatic startup downloads.** Nothing is fetched from the network when
  `omarchy-shell` starts or when the plugin loads.
- **Animations (viewer / preview / visualizer):** Run in a sandboxed iframe
  (`sandbox="allow-scripts"`) inside a Chromium window with no local file
  access and all network traffic routed to a dead proxy (`127.0.0.1:9`), with
  one exception — Google Fonts (`fonts.googleapis.com` / `fonts.gstatic.com`),
  which animations use to load "JetBrains Mono". Chromium caches it after the
  first run.
- **Marketplace tab & user-triggered Restore:** Fetches `index.json` and any
  animation you explicitly click **Install**, **Update**, or **Restore from
  Marketplace** on from GitHub (`raw.githubusercontent.com`) using
  `MarketplaceValidation.js` allowlists, `--proto =https`, and byte-size limits.
- **Now Playing overlay:** When enabled and an active MPRIS player reports an
  `https://` album-art URL (`mpris:artUrl`), Qt Quick `Image` fetches that image
  after `NowPlayingModel.sanitizeArtUrl()` validation (plain host, no userinfo,
  no `http://` or other schemes). Local `file://` art (no `..`) is loaded from
  disk.
- **Info panel:** Displays each animation's author as plain text (for bundled
  animations, `www.evoldigitalproductions.com`); it is not a link and makes no
  request.

## Design inspiration

### animations/nixie

Inspired by [joeparadiso/nixie-tube-clock](https://github.com/joeparadiso/nixie-tube-clock).
