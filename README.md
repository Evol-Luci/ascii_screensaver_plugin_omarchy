# ASCII Screensaver for Omarchy

*Last updated: December 29, 2026*

A living, growing ASCII screensaver and ambient audio visualizer for
[Omarchy](https://omarchy.org): **15 curated built-in animations** — including
14 v2.0.0 overhauls and the live PipeWire **Spectrum** audio visualizer — plus
a built-in community **Marketplace** with **60+ additional animations** (63 in
the live catalog).

Each animation is a small, self-contained web page drawn in text characters.
The plugin handles everything around it: idle timing, weighted random rotation,
the info panel, dismissing on input, a native Now Playing overlay, stereo live
audio capture (output monitor only — never microphone), interactive Play Mode
on supported scenes, and the native settings panel with an embedded live
preview.

![ASCII Screensaver v2.0.0 showcase](preview.png)

---

## Flagship Built-in Animations

All 15 built-in animations are enabled out of the box with equal weight (`5`).
Eleven highlights are shown below, alongside **boids** (Murmuration),
**crystals**, **moon**, and **spiderweb**:

| Animation | Preview | Description |
| --- | --- | --- |
| **aquarium** | ![aquarium](screenshots/aquarium.gif) | A living coral reef in pure ASCII: articulated fish school, forage, flee a prowling shark, and rest at night among kelp and coral under sunbeams, caustics, turtles, manta rays, and bioluminescent plankton. |
| **aurora** | ![aurora](screenshots/aurora.gif) | A northern night: rayed curtains, green to crimson, cycle from quiet arcs through a substorm with a corona overhead, over snowy peaks and a frozen lake that mirrors them. |
| **bonsai** | ![bonsai](screenshots/bonsai.gif) | A bonsai's life: an ensō is brushed on and a seed falls, then the tree grows year by year in one of six classic styles through blossom, full leaf, autumn colour, and snow, pruned each summer. |
| **crystals** | ![crystals](screenshots/crystals.gif) | A subterranean crystal cathedral: faceted hexagonal clusters shimmer with piezoelectric waves above a mirror-still pool, swaying glowworm threads, dripping water ripples, and a blind cave fish. |
| **incense** | ![incense](screenshots/incense.gif) | An altar at night: incense smoke curls up before a seated figure and a breathing lotus mandala; candles flicker, sticks burn down and are relit, a singing bowl sounds, petals fall. |
| **nixie** | ![nixie](screenshots/nixie.gif) | A vintage nixie-tube clock with cascading anti-poisoning sweeps, neon glow bloom, date strip, and configurable chassis housings. |
| **pendulum_wave** | ![pendulum_wave](screenshots/pendulum_wave.gif) | Pendulums of progressively shorter period drift in and out of phase in 3D or 2D, with optional Braille phase-wave ribbons. |
| **pipes** | ![pipes](screenshots/pipes.gif) | Glossy 3D pipes grow through a lattice, shaded like lit metal and drawn in ASCII by brightness, then dissolve and rebuild from a new angle. |
| **sandmandala** | ![sandmandala](screenshots/sandmandala.gif) | A radial-symmetry sand mandala stippled grain by grain with lotus rings and palace gates, held, then ceremonially swept away and rebuilt. |
| **spectrum** | ![spectrum](screenshots/spectrum.gif) | Live PipeWire stereo audio visualizer (`bars`, `mirror`, `wave`, `radial`, or `random` synced across monitors) with peak caps, sensitivity/speed tuning, and automatic demo animation when silent. |
| **terrarium** | ![terrarium](screenshots/terrarium.gif) | A closed glass ecosystem (bell jar, Wardian case, or dome cloche): plants grow and decay, fungi recycle litter, and a small food web cycles through days and seasons. |
| **thunderstorm** | ![thunderstorm](screenshots/thunderstorm.gif) | A storm with a life: it gathers, breaks, peaks, and clears to a rainbow, with branching bolts and gusting rain across four distinct landscapes. |

Forty-eight additional animations — including v2.0.0 overhauls of
**blackhole**, **fluid**, **planet**, **vinyl**, **volcano**, **jellyfish**,
**campfire**, **waterfall**, **mandelbrot**, **gameoflife**, **glitch_field**,
**attractor**, **crawl**, **cyber_deck**, **oscilloscope**, and **windchimes**,
plus community creations like **ant_farm**, **bioluminescent_tide**,
**cathedral_rose**, **clocktower**, **koi_pond**, **lantern_festival**,
**laundromat**, **lava_lamp**, **lighthouse**, **magnetic_filings**,
**midnight_study**, **night_train**, **origami**, **orrery**, **pulsar**,
**rainy_alley**, **reel_to_reel**, **seismograph**, **sonar**, **sumi_e**, and
**zen_garden** — are available on demand from the **Marketplace** tab.

---

## Installation

This is an Omarchy plugin (requires Omarchy Quattro / 4.5+ / 4.6+):

```bash
omarchy plugin add https://github.com/Evol-Luci/ascii_screensaver_plugin_omarchy.git --enable
```

This clones the plugin into
`~/.config/omarchy/plugins/io.github.evol-luci.ascii-screensaver/` and enables
it immediately, taking over from Omarchy's built-in idle service.

### Runtime dependencies

Not bundled — provided by stock Omarchy or standard system packages (see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details):

- `chromium` or `google-chrome-stable` (`google-chrome`) — animation & preview renderer
- `jq` — reads config and animation manifests
- `socat` — multi-monitor launch synchronization over Hyprland's event socket
- `python3` — stdlib FFT & stereo RMS/peak audio processor (no third-party packages)
- `parec` (PipeWire/PulseAudio) — captures `@DEFAULT_MONITOR@` output audio only (never microphone)
- `pactl` — checks whether an active, unmuted audio stream is playing
- `curl` — fetches Marketplace catalog & user-selected animations over HTTPS
- `wl-copy` *(optional)* — copy buttons for menu/hotkey snippets in the General page

Coming from the old AUR package or `install.sh`? See [MIGRATION.md](MIGRATION.md).

### Removal

```bash
omarchy plugin remove io.github.evol-luci.ascii-screensaver
```

Removing the plugin restores Omarchy's default idle service. Your settings
(`~/.config/ascii-screensaver/screensaver-config.json`) and any Marketplace
animations (`~/.config/omarchy/ascii-screensaver/animations/`) are left in
place in case you reinstall.

---

## What's New in v2.0.0

- **Bar Icon Quick-Launch Menu** — Left-click the bar icon (󱄄) to open
  settings; right-click to launch either the full multi-monitor **Screensaver**
  or a single-monitor ambient **Spectrum Visualizer** that stays open while you
  work on other screens (`Esc` or hover close button to dismiss).
- **Live Audio Visualizer (`spectrum`) & Stereo PipeWire Feed** — Built-in
  `spectrum` visualizer with 4 styles (`bars`, `mirror`, `wave`, `radial`, or
  `random` synced across monitors) driven by zero-dependency `parec` output
  monitor capture + stdlib Python FFT & stereo RMS/peak levels. Configure
  `rotation` (joins the weighted pool during audio) or `always` (overrides
  rotation whenever audio plays). Never auto-picked in silence, and never
  touches a microphone. Allowlisted audio-reactive Marketplace animations
  (`reel_to_reel`, `seismograph`, `lava_lamp`, `pulsar`, `sonar`) also receive
  live stereo audio.
- **Now Playing Overlay & Media Key Passthrough** — Native Omarchy-themed
  Quickshell layer-shell card over the screensaver and standalone visualizer
  showing album art (validated `file://` or `https://`), title, artist,
  play/pause status, and progress bar. Configurable corner (`bottom-left`,
  `bottom-right`, `top-left`, `top-right`) and visibility (`dim`, `autohide`,
  `always`). Media and volume keys pass through without dismissing the screen.
- **Interactive Play Mode** — Press **`I`** on supported animations
  (`ant_farm`, `magnetic_filings`, `origami`, `sonar`, `sumi_e`) to temporarily
  lift the dismiss shield and interact directly with the scene. Press **`Esc`**
  or click **`×`** in the top pill to return to normal screensaver mode.
- **Sidebar Weight Steppers & Sorting** — Tune random-pick weights (`0–20`)
  straight from the sidebar with inline **`− N +`** steppers (click or hold to
  repeat). Animations sort by weight descending, with `spectrum` pinned at the
  bottom.
- **Atomic Marketplace Updates & Safe v1.x Upgrading** — Built-in animations
  can receive newer Marketplace versions without losing your `enabled` state or
  weight. Downloads stage in a temporary directory and swap atomically so a
  failed or cancelled update never breaks an installed animation. Upgrading from
  v1.x configs that used animations moved to the Marketplace shows a one-click
  **Restore from Marketplace** banner — nothing is ever downloaded
  automatically at startup.
- **Hardened Idle & Compatibility** — Synced with Omarchy 4.5 / 4.6+ (Qt 6.12)
  `timeout=0` semantics, debounced track-change idle-inhibitor handling, and
  conservative browser-PID matching so video calls or presentations in other
  browser windows never lose their idle inhibitor.

---

## The Settings Panel

Open it by left-clicking the bar icon (󱄄), or from a terminal:

```bash
omarchy-shell shell summon io.github.evol-luci.ascii-screensaver '{}'
```

(`'{"select":"bonsai"}'` opens straight to one animation, `'{"select":"general"}'`
to General, `'{"select":"marketplace"}'` to the Marketplace.)

![Welcome page](screenshots/config_00.png)

**Animation pages.** Every animation has its own page with an embedded **live
preview** that updates as you tune palettes, speeds, styles, and more. **Full
Screen Preview** plays it exactly as the screensaver would. Each animation can
be enabled or disabled, given a random-pick weight, or uninstalled (built-ins
except `spectrum` can be reinstalled from the Marketplace).

![Animation settings with live preview](screenshots/config_01.png)

**General.** Toggle the screensaver and bar icon, pick **random** (weighted) or
**single** mode, configure idle delays before screensaver and lock, control
**Stay awake while playing** (`video`, `all`, or `off`), choose the **Spectrum
audio trigger** (`rotation` or `always`), configure the **Now Playing** overlay
(enable, corner, visibility), and copy ready-made Omarchy menu or Hyprland
hotkey snippets.

![General settings](screenshots/config_02.png)

**Marketplace.** Browse, search, filter (**A-Z**, **10 Newest**, **Random 10**),
install, update, or uninstall 60+ animations right from the panel.

![Marketplace](screenshots/marketplace_00.png)

---

## Building Your Own Animation

An animation is a folder with three files:

```
my-animation/
├── index.html      # the animation (required)
├── manifest.json   # name, description, author, settings (required)
└── preview.gif     # preview for the Marketplace (.gif/.png/.jpg)
```

### You don't need to know how to code

Point an AI assistant at this README and the animations repo's
[CONTRIBUTING.md](https://github.com/Evol-Luci/ascii-screensaver-animations/blob/main/CONTRIBUTING.md):

> "I want to build an animation for the Omarchy ASCII Screensaver. Read the
> 'Building Your Own Animation' section of its README and its CONTRIBUTING.md,
> then write the complete `index.html` and `manifest.json` for [YOUR IDEA]."

### What the plugin does for you

Don't write any of this yourself — the plugin wraps every animation in its own
viewer, which:

- shows the **info panel** (your manifest's `name`, `description` and
  `author`) when the screensaver starts;
- **dismisses** the screensaver on mouse or keyboard input (passing media and
  volume keys through) and hides the cursor;
- passes your settings in, and keeps multiple monitors in sync.

Your animation just draws.

### Rules

- **Self-contained.** Inline all JS and CSS. No scripts, images, stylesheets or
  frames from other hosts (a Google Fonts `@import` is the one exception), and
  no `fetch`, `XMLHttpRequest`, WebSocket, workers or `file:` URLs. The
  animation runs in a sandboxed frame with no network and no file access.
- **Handle resizing.** The screensaver can start before its window has its
  final size. Size your canvas in a `resize` handler, not just once at startup,
  or it will stay blank.
- **Under 2 MB** for the whole folder, preview included.

### Reading your settings

Settings arrive as URL query parameters. Read them at the top of your script,
falling back to your defaults:

```js
const params  = new URLSearchParams(location.search);
const speed   = parseFloat(params.get('speed') || '1');
const palette = params.get('palette') || 'terminal';
```

### `manifest.json`

The `id` must match the folder name. Each entry in `params` becomes a control
on the animation's settings page.

```json
{
  "id": "my-anim",
  "name": "My Cool Animation",
  "description": "A short, plain-text description of what this does.",
  "author": "Your Name",
  "version": "1.0.0",
  "preview": "preview.gif",
  "params": [
    { "key": "speed", "type": "range", "label": "Speed",
      "defaultValue": 1, "min": 0.1, "max": 5, "step": 0.1 },
    { "key": "palette", "type": "select", "label": "Palette",
      "defaultValue": "terminal", "options": ["terminal", "amber", "vaporwave"] },
    { "key": "stars", "type": "select", "label": "Stars",
      "defaultValue": 1, "options": [0, 1] }
  ]
}
```

A `select` with numeric options `[0, 1]` shows as an on/off switch. The full
rules (text limits, reserved setting names) are in CONTRIBUTING.md.

### Trying it locally

1. Put your folder in `~/.config/omarchy/ascii-screensaver/animations/`
   (create the directory if needed).
2. Open the settings panel — your animation appears in the sidebar, with its
   live preview and settings.

---

## Submitting to the Marketplace

1. Make a `preview.gif` (or `.png`/`.jpg`) of your animation in action.
2. Fork [ascii-screensaver-animations](https://github.com/Evol-Luci/ascii-screensaver-animations).
3. Add your folder under `animations/`.
4. Open a pull request. A bot validates it, renders it live in a real browser
   and posts the result next to your preview; a maintainer reviews and merges.

---

## Roadmap

Planned work and completed milestones are tracked in [docs/TODO.md](docs/TODO.md).

---

## License

GPL-3.0 — see [LICENSE](LICENSE).
