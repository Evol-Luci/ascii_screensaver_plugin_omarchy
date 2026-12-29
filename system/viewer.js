// Shared by viewer.html (the fullscreen screensaver) and preview.html (the
// settings panel's live preview). They are separate files only because
// Chromium on Wayland derives each window's app_id from the page's path and
// ignores --class, so a separate file is what lets Hyprland (and Service.qml)
// tell a preview window apart from a real screensaver window.
//
// The animation itself runs in a sandboxed iframe (opaque origin, scripts
// only): it can draw, but it cannot read local files, reach this page, or
// close the window. Everything a screensaver needs beyond drawing — the
// info panel and dismiss-on-input — lives here, so animation authors never
// write it themselves.
(function () {
    'use strict';

    const MODE = document.documentElement.dataset.mode || 'screensaver';
    const PREVIEW = MODE === 'preview';
    const VISUALIZER = MODE === 'visualizer';
    const params = new URLSearchParams(window.location.search);
    const animPath = params.get('path') || '';

    // Params addressed to this page rather than to the animation. Everything
    // else in the URL is the animation's own settings and is passed through.
    const VIEWER_KEYS = new Set([
        'anim', 'path', 'state', 'audioState', 'screensaver', 'interactive',
        'meta_title', 'meta_description', 'meta_author',
    ]);

    const baseParams = new URLSearchParams();
    params.forEach((value, key) => {
        if (!VIEWER_KEYS.has(key)) baseParams.set(key, value);
    });

    const frame = document.getElementById('anim-frame');

    function frameUrl(overrides) {
        const url = new URL(animPath);
        const merged = new URLSearchParams(baseParams);
        if (overrides) {
            for (const [key, value] of Object.entries(overrides)) {
                if (value === null || value === undefined) continue;
                merged.set(key, String(value));
            }
        }
        url.search = merged.toString();
        return url.toString();
    }

    // Only ever load a local animation file into the frame.
    if (!animPath.startsWith('file:///') || !animPath.endsWith('/index.html')) {
        console.error('[viewer] refusing to load animation path:', animPath);
        return;
    }

    startAudioFeed();
    if (PREVIEW) startPreview();
    else if (VISUALIZER) startVisualizer();
    else startScreensaver();

    // ── Ambient single-screen visualizer ───────────────────────────────────
    // Stays open on one monitor while the user works on other monitors: does
    // not hide the cursor and does not dismiss on mouse movement or unrelated
    // input. Hovering reveals a subtle close hint; Escape (when focused),
    // clicking the hint's close button, or closing the window exits cleanly.
    function startVisualizer() {
        frame.src = frameUrl(null);
        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') window.close();
        });

        const hoverLayer = document.getElementById('visualizer-hover-layer');
        const hint = document.getElementById('visualizer-hint');
        const closeBtn = document.getElementById('visualizer-close-btn');
        if (!hoverLayer || !hint) return;

        let hideTimer = null;
        let hintHovered = false;

        const scheduleHide = () => {
            if (hideTimer) clearTimeout(hideTimer);
            hideTimer = setTimeout(() => {
                if (!hintHovered) hint.classList.remove('visible');
            }, 2500);
        };

        const showHint = () => {
            hint.classList.add('visible');
            scheduleHide();
        };

        hoverLayer.addEventListener('mouseenter', showHint);
        hoverLayer.addEventListener('mousemove', showHint);
        hoverLayer.addEventListener('mouseleave', () => {
            if (hideTimer) clearTimeout(hideTimer);
            hideTimer = setTimeout(() => {
                if (!hintHovered) hint.classList.remove('visible');
            }, 250);
        });

        hint.addEventListener('mouseenter', () => {
            hintHovered = true;
            if (hideTimer) clearTimeout(hideTimer);
            hint.classList.add('visible');
        });
        hint.addEventListener('mouseleave', () => {
            hintHovered = false;
            scheduleHide();
        });

        if (closeBtn) {
            closeBtn.addEventListener('click', () => window.close());
        }
    }

    // ── Live audio feed (optional, used by `spectrum`) ────────────────────
    // Same JSONP pattern as startPreview(): reads a local runtime file and
    // posts the normalized FFT bands into the sandboxed iframe via postMessage
    // so the iframe never needs file access or network permissions.
    function startAudioFeed() {
        const audioPath = params.get('audioState') || '';
        if (!audioPath) return;
        if (!audioPath.startsWith('/') || audioPath.includes('..')
                || !/\/ascii-screensaver\/audio-state(?:-[A-Za-z0-9_-]+)?\.js$/.test(audioPath)) {
            console.error('[viewer] invalid audioState path:', audioPath);
            return;
        }

        window.__audioUpdate = (data) => {
            if (!data || typeof data !== 'object') return;
            if (!frame.contentWindow) return;
            frame.contentWindow.postMessage({
                type: 'audio',
                active: !!data.active,
                ts: Number(data.ts) || 0,
                level: Number(data.level) || 0,
                levelL: Number.isFinite(data.levelL) ? Number(data.levelL) : undefined,
                levelR: Number.isFinite(data.levelR) ? Number(data.levelR) : undefined,
                peakL: Number.isFinite(data.peakL) ? Number(data.peakL) : undefined,
                peakR: Number.isFinite(data.peakR) ? Number(data.peakR) : undefined,
                bands: Array.isArray(data.bands) ? data.bands : [],
            }, '*');
        };

        let pending = null;
        const pollAudio = () => {
            if (pending) pending.remove();
            const tag = document.createElement('script');
            tag.src = 'file://' + audioPath + '?t=' + Date.now();
            tag.onerror = () => {};
            document.head.appendChild(tag);
            pending = tag;
        };
        pollAudio();
        setInterval(pollAudio, 35);
    }

    // ── Screensaver ────────────────────────────────────────────────────────
    function startScreensaver() {
        frame.src = frameUrl(null);

        // window.close() works because Chromium runs this page in --app mode.
        let armed = false;
        setTimeout(() => { armed = true; }, 1500);
        const dismiss = () => {
            if (!armed) return;
            window.close();
        };

        const IGNORED_DISMISS_KEYS = new Set([
            'MediaPlayPause', 'MediaPlay', 'MediaPause', 'MediaStop',
            'MediaTrackNext', 'MediaTrackPrevious',
            'AudioVolumeUp', 'AudioVolumeDown', 'AudioVolumeMute',
            'XF86AudioPlay', 'XF86AudioPause', 'XF86AudioStop',
            'XF86AudioNext', 'XF86AudioPrev',
            'XF86AudioRaiseVolume', 'XF86AudioLowerVolume', 'XF86AudioMute',
        ]);

        const shield = document.getElementById('dismiss-shield');
        let lastX = -1, lastY = -1, moveCount = 0;
        const INTERACTIVE_ALLOWLIST = new Set([
            'ant_farm', 'magnetic_filings', 'origami', 'sonar', 'sumi_e',
        ]);
        const animId = params.get('anim') || '';
        const INTERACTIVE_ENABLED = params.get('interactive') === '1'
            && INTERACTIVE_ALLOWLIST.has(animId);
        let interactive = false;
        let interactiveHint = null;

        const setInteractive = (on) => {
            if (!INTERACTIVE_ENABLED) return;
            interactive = !!on;
            document.documentElement.classList.toggle('interactive-mode', interactive);
            shield.style.display = interactive ? 'none' : '';
            if (interactiveHint) interactiveHint.classList.toggle('visible', interactive);
            if (frame.contentWindow) {
                frame.contentWindow.postMessage({ type: 'interactive', active: interactive }, '*');
            }
            if (interactive) {
                frame.focus();
                if (frame.contentWindow) {
                    try { frame.contentWindow.focus(); } catch (_) {}
                }
            } else {
                try { frame.blur(); } catch (_) {}
                window.focus();
                lastX = -1; lastY = -1; moveCount = 0;
                armed = false;
                setTimeout(() => { armed = true; }, 300);
            }
        };

        if (INTERACTIVE_ENABLED) {
            // Interactive play-mode pill (plain textContent only — never HTML).
            interactiveHint = document.createElement('div');
            interactiveHint.id = 'interactive-hint';
            interactiveHint.setAttribute('role', 'status');
            interactiveHint.setAttribute('aria-live', 'polite');
            const hintLabel = document.createElement('span');
            hintLabel.textContent = 'Interactive Mode · Press Esc to return';
            const exitBtn = document.createElement('button');
            exitBtn.id = 'interactive-exit-btn';
            exitBtn.type = 'button';
            exitBtn.title = 'Exit interactive mode';
            exitBtn.setAttribute('aria-label', 'Exit interactive mode');
            exitBtn.textContent = '×';
            interactiveHint.appendChild(hintLabel);
            interactiveHint.appendChild(exitBtn);
            document.body.appendChild(interactiveHint);

            exitBtn.addEventListener('click', () => setInteractive(false));

            window.addEventListener('message', (ev) => {
                const m = ev && ev.data;
                if (!m || !interactive) return;
                if (m.type === 'exitInteractive' || (m.type === 'interactive' && m.active === false)) {
                    setInteractive(false);
                }
            });
        }

        shield.addEventListener('mousedown', dismiss);
        document.addEventListener('keydown', (e) => {
            if (INTERACTIVE_ENABLED && (e.key === 'i' || e.key === 'I')) {
                e.preventDefault();
                setInteractive(!interactive);
                return;
            }
            if (interactive) {
                if (e.key === 'Escape') {
                    e.preventDefault();
                    setInteractive(false);
                }
                return;
            }
            if (IGNORED_DISMISS_KEYS.has(e.key)) return;
            dismiss();
        });

        shield.addEventListener('mousemove', (e) => {
            if (lastX === -1) { lastX = e.clientX; lastY = e.clientY; return; }
            if (e.clientX === lastX && e.clientY === lastY) return;
            lastX = e.clientX; lastY = e.clientY;
            if (++moveCount > 10) dismiss();
        });

        showCredits({
            title: params.get('meta_title') || params.get('anim') || '',
            description: params.get('meta_description') || '',
            author: params.get('meta_author') || '',
        });
    }

    // Built with textContent only: title, description and author come from
    // a marketplace manifest written by whoever submitted the animation, so
    // they must never be parsed as HTML.
    function showCredits(meta) {
        if (!meta.title) return;

        const credits = document.createElement('div');
        credits.className = 'credits-popup';

        const addText = (tag, text, className) => {
            const el = document.createElement(tag);
            el.textContent = text;
            if (className) el.className = className;
            credits.appendChild(el);
        };

        addText('h2', meta.title);
        if (meta.description.trim()) {
            addText('p', 'Animation', 'credits-label');
            addText('p', meta.description);
        }
        if (meta.author.trim()) {
            credits.appendChild(document.createElement('hr'));
            addText('p', 'Credits', 'credits-label');
            addText('p', meta.author);
        }

        document.body.appendChild(credits);
        setTimeout(() => credits.classList.add('visible'), 100);
        setTimeout(() => credits.classList.remove('visible'), 4500);
        setTimeout(() => credits.remove(), 6500);
    }

    // ── Live preview ───────────────────────────────────────────────────────
    // The settings panel rewrites a small JSONP file whenever a setting
    // changes: `window.__previewUpdate({...params})`. A <script> tag can load
    // a file:// URL from a file:// page without --allow-file-access-from-files
    // (fetch() cannot), so this polls by re-adding that tag, and reloads the
    // animation with the new params whenever they differ from the last ones.
    function startPreview() {
        const statePath = params.get('state') || '';
        if (!statePath.startsWith('/') || statePath.includes('..')
                || !statePath.endsWith('/ascii-screensaver/preview-state.js')) {
            console.error('[preview] invalid state path:', statePath);
            frame.src = frameUrl(null);
            return;
        }

        let lastState = null;
        window.__previewUpdate = (state) => {
            if (!state || typeof state !== 'object') return;
            const serialized = JSON.stringify(state);
            if (serialized === lastState) return;
            lastState = serialized;
            frame.src = frameUrl(state);
        };

        let pending = null;
        const poll = () => {
            if (pending) pending.remove();
            const tag = document.createElement('script');
            tag.src = 'file://' + statePath + '?t=' + Date.now();
            tag.onerror = () => {
                // No state written yet: show the animation with its defaults.
                if (lastState === null) window.__previewUpdate({});
            };
            document.head.appendChild(tag);
            pending = tag;
        };
        poll();
        setInterval(poll, 300);
    }
})();
