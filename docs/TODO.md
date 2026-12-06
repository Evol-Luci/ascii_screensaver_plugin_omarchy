# ASCII Screensaver — Roadmap

> Started 2026-09-20; updated 2026-09-26. §1–§3 are done and kept as a record
> of what was decided; §4 is the next planned feature.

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

**Status: DONE (2026-09-20).** The bundled `screensaver-config.json` ships
neutral defaults: all 30 built-ins enabled with default params, the ten
flagships (aquarium, aurora, bonsai, incense, nixie, pendulum_wave, pipes,
sandmandala, terrarium, thunderstorm) at weight 9 and the rest at weight 1, and
no personal timing — so the General page falls back to Omarchy's idle settings
until you set your own.

---

## 4. Now Playing Over the Screensaver (In Progress on `nightly`)

> Captured: 2026-09-26; design finalized: 2026-12-05 (`docs/specs/2026-12-05-now-playing-and-spectrum-design.md`).

**Goal:** When music is playing and the screensaver starts (by default only *video*
holds it off — see `mediaStayAwake`), show what's playing in a native Omarchy-themed
Quickshell layer-shell overlay, and let media keys control playback without waking the screen.

- Corner configurable on General page (`bottom-left` default, `bottom-right`, `top-left`, `top-right`), shown on every screensaver monitor.
- General-page enable toggle + visibility mode (`dim` default after 5 s, `autohide` after 6 s, `always`).
- Display-only (`mask: Region {}`, no keyboard focus), showing album art (`file://` and `https://` only + icon fallback), track title, artist, progress bar, and play/pause status.
- Paused state shows briefly (~5 s) then fades out until resumed; stopped hides immediately.
- `viewer.js` ignores media and volume keys in its dismiss handler.

---

## 5. Built-in `spectrum` ASCII Audio Visualizer (In Progress on `nightly`)

> Designed: 2026-12-05 (`docs/specs/2026-12-05-now-playing-and-spectrum-design.md`).

**Goal:** Ship a built-in music/audio visualizer (`animations/spectrum/index.html`) with
full library parity (styles: `random`, `bars`, `mirror`, `wave`, `radial`; palettes; speed;
sensitivity; bars; peaks) driven by stock PipeWire (`parec`) + stdlib Python FFT via JSONP
→ `postMessage` into the sandboxed viewer iframe (with synthetic demo fallback during silent preview).

- Two audio-trigger modes (exposed on both Spectrum's page and General page):
  - **Rotation when audio plays** (default): joins the weighted random pool when audio is playing.
  - **Always when audio plays**: plays Spectrum whenever audio is playing at screensaver launch.
- Never picked automatically when silent; strictly downstream of `mediaStayAwake` so video
  playback still holds off the screensaver.

---

## Related Files

- `README.md` — user guide, including "Building Your Own Animation"
- [animations repo `CONTRIBUTING.md`](https://github.com/Evol-Luci/ascii-screensaver-animations/blob/main/CONTRIBUTING.md) — full authoring and submission rules
- `AGENTS.md` — architecture notes and debugging lessons for anyone working on the code
- `docs/specs/`, `docs/plans/`, `docs/superpowers/` — design specs and implementation plans
- `MIGRATION.md` — moving from the old AUR package / `install.sh`
