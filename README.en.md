# window-special-effects · focused-window glow

**A travelling cool light around the window you are using.**
Omarchy / Hyprland 0.57+ / Quickshell 0.3.2+ · GPU shader · idle stop-frame by default

![Glow effect](docs/screenshots/glow.jpg)

Only the focused window gets the effect: one small Wayland layer surface hugging the window, driven by an editable GLSL shader. The built-in effect is Glow. Corner radius follows the system; rendering stops when idle.

## Features

- Focused window only, tracked by a small Hyprland Lua bridge.
- **Discrete GPU by default** when an NVIDIA GPU is available (PRIME render offload); WINDOW_EFFECTS_GPU=integrated opts out.
- **Low usage**: 30 fps by default; the frame timer stops after the configured idle delay while the last frame stays visible, so idle CPU is ~0%.
- Edges: all four, single edge, or opposite pairs; screen reserved areas are handled.
- Brightness, clarity, density, opacity, edge width, glow extent, speed, FPS, fullscreen, idle pause.
- **Custom color**: 8 presets plus a HEX field, applied to the sweep, halo and border.
- **Breathing**: on/off with adjustable depth and speed; changes glow intensity/reach, not window geometry.
- **Custom idle delay**: 0.5–15 s, then the frame timer stops.
- No radius setting: the shader uses Hyprland decoration:rounding.
- Settings panel, W/D/0 hotkeys, CLI, editable effects.

![Settings](docs/screenshots/settings.jpg)

## Requirements

- Omarchy, or Hyprland 0.57+ with the Lua configuration API
- Quickshell 0.3.2+, Qt 6.12
- qsb (qt6-shadertools) only when editing shaders; install.sh tries to fetch it
- Optional NVIDIA GPU with a working driver

## Install

    git clone https://github.com/seedcm/window-special-effects.git
    cd window-special-effects
    ./install.sh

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
    window-effects set idlePause false
    window-effects set fps 60
    window-effects reload
    window-effects doctor

Set keys: enabled, effect, position, brightness, clarity, density, opacity, color, breathing, breathDepth, breathSpeed, idleDelay, thickness, speed, padding, fps, fullscreen, idlePause.

## GPU

The launcher checks nvidia-smi and, when present, sets PRIME/EGL offload variables before starting Quickshell. To stay on the integrated GPU:

    echo WINDOW_EFFECTS_GPU=integrated > ~/.config/window-effects/gpu.env
    systemctl --user restart window-effects.service

Check the renderer:

    QSG_INFO=1 qs -c window-effects 2>&1 | grep -i 'OpenGL VENDOR'

## Performance

On this machine (Intel Core Ultra 7 155H, RTX 4060, 3072×1920@165):

| State | One-core CPU |
| --- | --- |
| Idle, last frame visible | 0.0% |
| Glow at 30 fps (default, NVIDIA) | ~1.6% |

Quickshell idle RSS is about 180 MB including the settings panel QML/GPU cache. Turn idle pause off if you want continuous animation.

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
