#!/usr/bin/env python3
"""Idempotently install/remove the Hyprland Lua bridge and shortcut block."""
from __future__ import annotations
import argparse, re, shutil, subprocess, time
from pathlib import Path

HOME = Path.home()
HYPR = HOME / ".config" / "hypr"
BRIDGE = HYPR / "window-effects.lua"
HYPRLAND = HYPR / "hyprland.lua"
BINDINGS = HYPR / "bindings.lua"
REQUIRE = 'require("hypr.window-effects")'
MARK = "-- Window Special Effects: focused-window geometry + key pulses."
BEGIN = "-- window-special-effects shortcuts BEGIN"
END = "-- window-special-effects shortcuts END"


def backup(path: Path) -> None:
    if path.exists():
        shutil.copy2(path, path.with_name(path.name + ".bak." + time.strftime("%Y%m%d%H%M%S")))


def read(path: Path) -> str:
    return path.read_text() if path.exists() else ""


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def remove_block(text: str) -> str:
    text = re.sub(r"\n?" + re.escape(MARK) + r"\n" + re.escape(REQUIRE) + r"\n", "\n", text)
    text = re.sub(r"\n?" + re.escape(BEGIN) + r".*?" + re.escape(END) + r"\n?", "\n", text, flags=re.S)
    idx = text.find("-- window-special-effects shortcuts")
    if idx >= 0:
        text = text[:idx].rstrip() + "\n"
    return text


def reload_hypr(no_reload: bool) -> int:
    if no_reload:
        return 0
    try:
        subprocess.run(["hyprctl", "reload"], check=False, capture_output=True, timeout=15)
        out = subprocess.run(["hyprctl", "configerrors"], capture_output=True, text=True, timeout=10)
        errors = (out.stdout or "").strip()
        if errors:
            print("Hyprland config errors:\n" + errors)
            return 1
    except FileNotFoundError:
        print("hyprctl not found; skipped reload")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--remove", action="store_true")
    ap.add_argument("--bridge", required=True)
    ap.add_argument("--shortcuts", required=True)
    ap.add_argument("--no-reload", action="store_true")
    args = ap.parse_args()

    if args.remove:
        if BINDINGS.exists():
            backup(BINDINGS)
            write(BINDINGS, remove_block(read(BINDINGS)))
        if HYPRLAND.exists():
            backup(HYPRLAND)
            write(HYPRLAND, remove_block(read(HYPRLAND)))
        if BRIDGE.exists():
            BRIDGE.unlink()
        print("removed Hyprland bridge and shortcuts")
        return reload_hypr(args.no_reload)

    HYPR.mkdir(parents=True, exist_ok=True)
    shutil.copy2(args.bridge, BRIDGE)

    hl = read(HYPRLAND)
    if REQUIRE not in hl and "require('hypr.window-effects')" not in hl:
        backup(HYPRLAND)
        if not hl.endswith("\n"):
            hl += "\n"
        write(HYPRLAND, hl + "\n" + MARK + "\n" + REQUIRE + "\n")

    shortcuts = Path(args.shortcuts).read_text()
    bind = read(BINDINGS)
    if BEGIN in bind:
        bind = re.sub(re.escape(BEGIN) + r".*?" + re.escape(END) + r"\n?", shortcuts.rstrip() + "\n", bind, flags=re.S)
        backup(BINDINGS)
        write(BINDINGS, bind)
    else:
        idx = bind.find("-- window-special-effects shortcuts")
        if idx >= 0:
            bind = bind[:idx].rstrip() + "\n"
        backup(BINDINGS)
        if not bind.endswith("\n"):
            bind += "\n"
        write(BINDINGS, bind + "\n" + shortcuts)

    print("installed Hyprland bridge and shortcuts")
    return reload_hypr(args.no_reload)


if __name__ == "__main__":
    raise SystemExit(main())
