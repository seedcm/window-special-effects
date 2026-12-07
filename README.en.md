# window-special-effects · focused-window effects

**A breathing light around the window you are actually using.**  
Omarchy / Hyprland 0.57+ / Quickshell 0.3.2+ · GPU fragment shaders · no particle process

![Fire effect](docs/screenshots/fire.jpg)

Only the focused window gets an effect. The overlay is one small Wayland layer surface that hugs the window, not a full-screen quad. It follows focus, and stops completely when effects are off, no window is focused, or the settings panel is open.

## Effects

| Fire | Ripple | Glow |
| --- | --- | --- |
| Flames licking up from the window edge; key presses and bass feed them. | Water rings spreading from the frame; louder audio makes them denser. | A cool highlight travelling around the border; quiet but present. |
| ![Fire](docs/screenshots/fire.jpg) | ![Ripple](docs/screenshots/ripple.jpg) | ![Glow](docs/screenshots/glow.jpg) |

## Features

- Focused window only, tracked by a tiny Hyprland Lua bridge.
- No sliding frame on focus change: the old surface is hidden immediately and the new one fades in after the window settles. Reserved bar space is subtracted so the effect does not shift down.
- GPU shader effects: no CPU particles, no screen capture, no per-frame file IO.
- Three built-in effects, plus an editable QML + GLSL effect format.
- Positions: all four edges, one edge, or two opposite edges.
- Brightness, clarity, density, opacity; edge width, glow radius, speed, FPS, corner radius.
- Keyboard pulse, microphone, system-audio monitoring; low/mid/high band meters.
- Settings panel with live preview; changes apply immediately and are saved.
- Hotkeys, CLI, systemd user service, Omarchy theme colours.
- Input-transparent overlay; settings panel takes the keyboard only while open.

![Settings](docs/screenshots/settings.jpg)

## Requirements

- Omarchy, or Hyprland 0.57+ with the Lua configuration API
- Quickshell 0.3.2+
- Qt 6.12, PipeWire/PulseAudio, gcc/make
- qsb (qt6-shadertools) only when editing shaders; install.sh tries to fetch it

Tested on Omarchy / Hyprland 0.57.2 / Quickshell 0.3.2 / Qt 6.12.1. Everything installs under the current user; no sudo.

## Install

    git clone https://github.com/seedcm/window-special-effects.git
    cd window-special-effects
    ./install.sh

The installer builds the audio helper, installs the Quickshell config, seeds effects, creates a systemd user service, and appends Super+Alt shortcuts to ~/.config/hypr/bindings.lua after backups.

Options:

    ./install.sh --dev          # symlink the config and effects to this checkout
    ./install.sh --no-service   # do not install/start the systemd user unit
    ./install.sh --no-hypr      # do not touch ~/.config/hypr
    ./install.sh --no-build     # skip the C audio helper
    ./install.sh --no-start     # install but do not start

Check it:

    window-effects doctor
    window-effects status

## Hotkeys

| Shortcut | Action |
| --- | --- |
| Super + Alt + W | toggle effects |
| Super + Alt + E | next effect |
| Super + Alt + 1 / 2 / 3 | fire / ripple / glow |
| Super + Alt + 0 | off |
| Super + Alt + D | settings |

## CLI

    window-effects toggle
    window-effects on / off
    window-effects effect fire|ripple|glow|next|prev
    window-effects settings
    window-effects status
    window-effects set brightness 1.2
    window-effects set position top
    window-effects set playback true
    window-effects list-effects
    window-effects reload   # restarts the service so a new QSB is picked up
    window-effects doctor

Settable keys: enabled, effect, position, brightness, clarity, density, opacity, thickness, speed, padding, radius, fps, fullscreen, keyboard, keyGain, mic, playback, audioGain, smoothing.

## Reactivity

- Keyboard: Hyprland writes a small counter to $XDG_RUNTIME_DIR/window-effects-key.tick on each key; Quickshell watches it with inotify. No per-key process.
- System audio: records the default sink monitor (music, video, games), not the microphone. Off by default.
- Microphone: off by default; when enabled, records the default source continuously.
- The C helper reads 16 kHz mono, computes RMS plus low/mid/high bands, and prints JSON at 30 Hz. It exits when both toggles are off. Measured about 0.2% of one core and 5 MB RSS.

## Your own effects

    window-effects new-effect plasma --name "Plasma"
    $EDITOR ~/.config/window-effects/effects/plasma/shader.frag
    window-effects compile plasma
    window-effects reload   # restarts the service so a new QSB is picked up
    window-effects effect plasma

Each effect directory contains effect.qml, shader.frag, shader.frag.qsb, and effect.json. The QML root declares the host contract; the shader is Qt 6 Vulkan-style GLSL with a std140 uniform block whose first two members are qt_Matrix and qt_Opacity.

Tutorial, uniforms and SDF snippets: [docs/effects.md](docs/effects.md).

## Performance

Measured with the systemd service on an Intel Core Ultra 7 155H / Intel Arc iGPU at 3072×1920@165:

| State | One-core CPU |
| --- | --- |
| Effects off | 0.0% |
| Fire at 30 fps | ~2.8% |
| Fire at 60 fps (default) | ~4.2% |
| Audio helper | ~0.2% steady |

The Quickshell process uses about 180 MB RSS, mostly the QML runtime rather than the effect pixels. The shader returns early for the window interior and only paints the border band; there is one surface per focused window. Lower the FPS in settings for less CPU, or turn system-audio monitoring off.

## Troubleshooting

    window-effects doctor
    hyprctl configerrors
    cat /run/user/1000/window-effects-state.json
    journalctl --user -u window-effects.service -n 50 --no-pager

- No border: check that ~/.config/hypr/hyprland.lua contains require("hypr.window-effects"), and that the state file has the focused window geometry.
- Settings do not open: window-effects service restart, then qs -c window-effects ipc call effects ping.
- Hotkeys do nothing: check hyprctl binds -j for 窗口特效, and that window-effects is on PATH. Test window-effects toggle in a terminal.
- Audio stays at zero: check the default sink with pactl info, then toggle system audio off/on. The microphone is opt-in.
- Fullscreen apps: layer-shell overlays usually sit under fullscreen windows; that is compositor layering.
- Shader edits are not visible: run window-effects compile, then window-effects reload (or restart the service for effect.qml changes).

## Uninstall

    ./uninstall.sh
    ./uninstall.sh --purge

The config and custom effects are kept unless --purge is used.

## Ideas

The next steps are listed in [docs/IDEAS.md](docs/IDEAS.md): bar capsule, per-app rules, battery/thermal downshift, lock/idle pause, configurable hotkeys, adaptive FPS, mouse response, focus transitions, effect packs, in-app editor, accessibility, merging into the Omarchy shell plugin.

Reply with the numbers you want first.

## License

MIT. See [LICENSE](LICENSE).
