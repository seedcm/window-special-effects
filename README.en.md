# window-special-effects · focused-window glow

**A travelling cool light around the window you are using.**
Omarchy / Hyprland 0.57+ / Quickshell 0.3.2+ · GPU shader · idle breathing / stop-frame

![Glow effect](docs/screenshots/glow.jpg)

Only the focused window gets the effect: one small Wayland layer surface hugging the window, driven by an editable GLSL shader. The built-in effect is Glow. Corner radius follows the system; idle drops to a low-rate breath, then stops when breathing is off.

## Features

- Focused window only, tracked by a small Hyprland Lua bridge.
- **Discrete GPU by default** when an NVIDIA GPU is available (PRIME render offload); WINDOW_EFFECTS_GPU=integrated opts out.
- **Low usage**: 30 fps by default; with breathing off the frame timer stops after the idle delay (0%). With breathing on it keeps a low-rate 8 fps pulse (~1%).
- Edges: all four, single edge, or opposite pairs; screen reserved areas are handled.
- Brightness, clarity, density, opacity, edge width, glow extent, speed, FPS, fullscreen, idle pause.
- **Custom color**: 8 presets and a HEX field; the random-color sub-option under system takeover smoothly changes every 6–13 s, and manually picking a color disables it.
- **system-fps-show integration**: choose one source — focus row (process CPU/GPU/memory + FPS) or global row (system CPU/GPU/memory, no FPS); they are mutually exclusive. Maps them to speed, brightness, thermal derating, memory-pressure density and low-FPS protection. Falls back to local process sampling when data is unavailable.
- **Breathing**: on/off with adjustable depth and speed; changes glow intensity/reach, not window geometry.
- **Custom idle delay**: 0.5–15 s, then the frame timer stops; breathing keeps a low-rate pulse.
- **GPU / CPU renderer**: switch in settings. GPU uses the discrete GPU by default; CPU uses Mesa llvmpipe software OpenGL.
- **Motion**: clockwise, counter-clockwise, or gather the bright part toward the left/right/top/bottom edge.
- **System takeover master switch**: when enabled, it owns CPU/GPU adaptation, thermal/memory derating, random color, animation brightness takeover and system-fps-show FPS protection. When disabled, every value and the color come from your manual settings. Breathing speed is always manual. Transitions ease over ~0.7 s.
- No radius setting: the shader uses Hyprland decoration:rounding.
- Settings panel, W/D/0 hotkeys, CLI, editable effects.

![Settings](docs/screenshots/settings.jpg)

![Adaptive](docs/screenshots/settings-adaptive.jpg)



## Requirements

- Omarchy, or Hyprland 0.57+ with the Lua configuration API
- Quickshell 0.3.2+, Qt 6.12
- qsb (qt6-shadertools) only when editing shaders; install.sh tries to fetch it
- Optional NVIDIA GPU with a working driver

## Install

    git clone https://github.com/seedcm/window-special-effects.git
    cd window-special-effects
    ./install.sh

### One-command build + install

    ./build-install.sh

It runs the tests, compiles shaders, installs, then runs doctor/status. For development:

    ./build-install.sh --dev

Other flags: --pull, --skip-tests, --no-verify, plus install.sh's --no-hypr / --no-service / --no-start / --prefix.

The installer copies the runtime, installs the CLI and GPU launcher, seeds the Glow effect, links the Quickshell config, installs the systemd user service and adds the Hyprland bridge/shortcuts.

    ./install.sh --dev          # symlink config/effects to this checkout
    ./install.sh --no-service   # no systemd unit
    ./install.sh --no-hypr      # do not edit ~/.config/hypr
    ./install.sh --no-start     # install but do not start

## Hotkeys

| Shortcut | Action |
| --- | --- |
| Super + Alt + W | toggle |
| Super + Alt + D | settings |
| Super + Alt + 0 | off |

## CLI

    window-effects toggle
    window-effects settings
    window-effects status
    window-effects set brightness 1.2
    window-effects set color "#8be7ff"
    window-effects set breathing true
    window-effects set breathDepth 0.35
    window-effects set breathSpeed 1.0
    window-effects set idleDelay 2.2
    window-effects set renderer gpu
    window-effects set motion ccw
    window-effects set idlePause false
    window-effects set fps 60
    window-effects reload
    window-effects doctor

Set keys: enabled, effect, position, brightness, clarity, density, opacity, color, randomColor, breathing, breathDepth, breathSpeed, idleDelay, renderer, motion, adaptive, systemTakeover, brightnessTakeover, fpsFollow, fpsTarget, dataMode, takeoverMin, thickness, speed, padding, fps, fullscreen, idlePause.

## GPU

The launcher checks nvidia-smi and, when present, sets PRIME/EGL offload variables before starting Quickshell. To stay on the integrated GPU:

    echo WINDOW_EFFECTS_GPU=integrated > ~/.config/window-effects/gpu.env
    systemctl --user restart window-effects.service

Check the renderer:

    QSG_INFO=1 qs -c window-effects 2>&1 | grep -i 'OpenGL VENDOR'

CPU rendering (Mesa llvmpipe; ShaderEffect still works, at a higher cost):

    window-effects set renderer cpu

Back to GPU:

    window-effects set renderer gpu

## Performance

On this machine (Intel Core Ultra 7 155H, RTX 4060, 3072×1920@165):

| State | One-core CPU |
| --- | --- |
| Breathing off, idle stop-frame | 0.0% |
| Breathing on, idle 8 fps | ~1.0% |
| Glow at 30 fps (default, NVIDIA) | ~1.6% |
| CPU renderer (llvmpipe) | noticeably higher |
| Adaptive metrics sampling (1 s) | ~0.7% | scales with process-tree size |

Quickshell idle RSS is about 180–240 MB depending on whether the settings panel has been opened. Turn idle pause off for continuous full-rate animation; turn breathing off for a true 0% idle frame timer.

## Effects

    window-effects new-effect plasma --name "Plasma"
    $EDITOR ~/.config/window-effects/effects/plasma/shader.frag
    window-effects compile plasma
    window-effects reload

Tutorial and shader contract: [docs/effects.md](docs/effects.md).

## Troubleshooting

    window-effects doctor
    hyprctl configerrors
    journalctl --user -u window-effects.service -n 50 --no-pager

- No border: check the Hyprland bridge require line and the runtime state file.
- Stuck animation: window-effects set idlePause false.
- Shader edits do not appear: window-effects compile glow, then window-effects reload.
- Wrong GPU: set WINDOW_EFFECTS_GPU=integrated or check the renderer line above.

## Uninstall

    ./uninstall.sh
    ./uninstall.sh --purge

Config and custom effects are kept unless --purge is used.

## Ideas

See [docs/IDEAS.md](docs/IDEAS.md).

## License

MIT.
