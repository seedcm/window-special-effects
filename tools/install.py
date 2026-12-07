#!/usr/bin/env python3
"""Install Window Special Effects for the current user (no sudo)."""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()


def env_path(name: str, fallback: Path) -> Path:
    value = os.environ.get(name)
    return Path(value).expanduser() if value else fallback


PREFIX = env_path("PREFIX", HOME / ".local")
APP_DIR = env_path("WINDOW_EFFECTS_HOME", PREFIX / "lib" / "window-effects")
BIN_DIR = PREFIX / "bin"
CONFIG_HOME = env_path("XDG_CONFIG_HOME", HOME / ".config")
CONFIG_DIR = env_path("WINDOW_EFFECTS_CONFIG_DIR", CONFIG_HOME / "window-effects")
QS_CONFIG = CONFIG_HOME / "quickshell" / "window-effects"
SYSTEMD_DIR = CONFIG_HOME / "systemd" / "user"
UNIT = SYSTEMD_DIR / "window-effects.service"


def say(msg: str) -> None:
    print("  " + msg, flush=True)


def step(msg: str) -> None:
    print("\n==> " + msg, flush=True)


def run(cmd, **kwargs):
    print("    $ " + " ".join(str(c) for c in cmd), flush=True)
    return subprocess.run(cmd, **kwargs)


def backup(path: Path) -> None:
    if path.exists() or path.is_symlink():
        target = path.with_name(path.name + ".bak." + time.strftime("%Y%m%d%H%M%S"))
        if path.is_dir() and not path.is_symlink():
            shutil.move(str(path), str(target))
        else:
            shutil.copy2(str(path), str(target), follow_symlinks=False)
        say("backup " + str(target))


def copy_tree(src: Path, dst: Path) -> None:
    if dst.exists() or dst.is_symlink():
        if dst.is_dir() and not dst.is_symlink():
            shutil.rmtree(dst)
        else:
            dst.unlink()
    shutil.copytree(src, dst)


def find_qsb() -> tuple[Path, Path] | None:
    candidates = []
    which = shutil.which("qsb")
    if which:
        candidates.append(Path(which))
    candidates.append(APP_DIR / "qsb" / "qsb")
    candidates.append(ROOT / ".tools" / "qsb" / "qsb")
    for path in candidates:
        if path.is_file() and os.access(path, os.X_OK):
            return path, path.parent
    return None


def qsb_env(qsb: tuple[Path, Path] | None) -> dict:
    env = os.environ.copy()
    if qsb:
        base = qsb[1]
        lib = base / "lib"
        if lib.is_dir():
            old = env.get("LD_LIBRARY_PATH", "")
            env["LD_LIBRARY_PATH"] = str(lib) + (":" + old if old else "")
        env["WINDOW_EFFECTS_QSB_DIR"] = str(base)
    return env


def build_audio(skip: bool) -> bool:
    if skip:
        say("skipped audio build (--no-build)")
        return (ROOT / "build" / "wse-audio").is_file()
    step("Building the audio level helper")
    proc = run(["make", "audio"], cwd=ROOT)
    if proc.returncode != 0:
        print("  audio helper build failed; mic/playback response will be unavailable", file=sys.stderr)
        return False
    return True


def install_qsb() -> tuple[Path, Path] | None:
    step("Checking the shader compiler")
    found = find_qsb()
    if found is None:
        dest = APP_DIR / "qsb"
        say("qsb not installed; fetching qt6-shadertools into " + str(dest) + " (no root)")
        proc = run([str(ROOT / "tools" / "fetch-qsb.sh"), str(dest)], env=os.environ.copy())
        found = find_qsb() if proc.returncode == 0 else None
    if found:
        say("qsb: " + str(found[0]))
        src_dir = found[1]
        if src_dir == (ROOT / ".tools" / "qsb") and not (APP_DIR / "qsb" / "qsb").exists():
            APP_DIR.mkdir(parents=True, exist_ok=True)
            shutil.copytree(src_dir, APP_DIR / "qsb", dirs_exist_ok=True)
            say("qsb bundled in " + str(APP_DIR / "qsb"))
    else:
        say("qsb unavailable; built-in effects still work, editing needs qt6-shadertools")
    return found


def ensure_config(existing: bool) -> None:
    step("Installing config and effects")
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    effects_dest = CONFIG_DIR / "effects"

    if DEV:
        if effects_dest.is_symlink():
            effects_dest.unlink()
        elif effects_dest.exists():
            backup(effects_dest)
        effects_dest.symlink_to(ROOT / "effects", target_is_directory=True)
        say("dev effects symlink -> " + str(ROOT / "effects"))
    else:
        effects_dest.mkdir(parents=True, exist_ok=True)
        for src in sorted((ROOT / "effects").iterdir()):
            if not src.is_dir() or not (src / "effect.qml").is_file():
                continue
            dst = effects_dest / src.name
            if not (dst / "effect.qml").is_file():
                shutil.copytree(src, dst, dirs_exist_ok=True)
                say("effect " + src.name)

    catalog = effects_dest / "index.json"
    if not catalog.exists():
        shutil.copy2(ROOT / "effects" / "index.json", catalog)
        say("catalog index.json")
    if not (CONFIG_DIR / "config.json").exists():
        shutil.copy2(ROOT / "config.example.json", CONFIG_DIR / "config.json")
        say("default config.json")

    env = os.environ.copy()
    env["WINDOW_EFFECTS_CONFIG_DIR"] = str(CONFIG_DIR)
    env["WINDOW_EFFECTS_HOME"] = str(APP_DIR)
    cli = BIN_DIR / "window-effects"
    if cli.exists():
        run([str(cli), "rescan"], env=env, capture_output=True)


def install_app(compiled_audio: bool) -> None:
    step("Installing the app into " + str(APP_DIR))
    APP_DIR.mkdir(parents=True, exist_ok=True)
    copy_tree(ROOT / "shell", APP_DIR / "shell")
    copy_tree(ROOT / "templates", APP_DIR / "templates")
    if compiled_audio and (ROOT / "build" / "wse-audio").is_file():
        shutil.copy2(ROOT / "build" / "wse-audio", APP_DIR / "wse-audio")
        (APP_DIR / "wse-audio").chmod(0o755)
    BIN_DIR.mkdir(parents=True, exist_ok=True)
    cli_dest = BIN_DIR / "window-effects"
    if cli_dest.is_symlink() or cli_dest.exists():
        cli_dest.unlink()
    shutil.copy2(ROOT / "bin" / "window-effects", cli_dest)
    cli_dest.chmod(0o755)
    say(str(BIN_DIR / "window-effects"))
    say(str(APP_DIR / "wse-audio"))


def install_qs_config() -> None:
    step("Linking the Quickshell config")
    QS_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    target = ROOT / "shell" if DEV else APP_DIR / "shell"
    if QS_CONFIG.is_symlink() or QS_CONFIG.is_file():
        QS_CONFIG.unlink()
    elif QS_CONFIG.exists():
        backup(QS_CONFIG)
    QS_CONFIG.symlink_to(target, target_is_directory=True)
    say(str(QS_CONFIG) + " -> " + str(target))


def install_service(with_service: bool, start_it: bool) -> None:
    step("Installing the systemd user service")
    if not with_service:
        say("skipped (--no-service); use 'qs -c window-effects -d' or run ./install.sh again")
        return
    qs = shutil.which("qs")
    if not qs:
        print("  qs is not on PATH; cannot create the service", file=sys.stderr)
        return
    SYSTEMD_DIR.mkdir(parents=True, exist_ok=True)
    text = (ROOT / "systemd" / "window-effects.service").read_text()
    text = text.replace("@QS@", qs).replace("@APP_DIR@", str(APP_DIR))
    if UNIT.exists() and UNIT.read_text() != text:
        backup(UNIT)
    UNIT.write_text(text)
    say(str(UNIT))
    run(["systemctl", "--user", "daemon-reload"], capture_output=True)
    run(["systemctl", "--user", "enable", "window-effects.service"], capture_output=True)
    if not start_it:
        say("enabled; not started (--no-start)")
        return
    proc = run(["systemctl", "--user", "restart", "window-effects.service"], capture_output=True)
    if proc.returncode != 0:
        print("  service restart failed; starting qs directly", file=sys.stderr)
        run(["qs", "-c", "window-effects", "-d"], capture_output=True)


def install_hypr(with_hypr: bool) -> None:
    step("Installing Hyprland bridge and shortcuts")
    if not with_hypr:
        say("skipped (--no-hypr)")
        return
    bridge = ROOT / "hypr" / "window-effects.lua"
    shortcuts = ROOT / "hypr" / "shortcuts.lua"
    run([sys.executable, str(ROOT / "tools" / "install-hypr.py"),
         "--bridge", str(bridge), "--shortcuts", str(shortcuts)])


def wait_for_ipc(seconds: float = 6.0) -> bool:
    deadline = time.time() + seconds
    while time.time() < deadline:
        proc = subprocess.run(["qs", "-c", "window-effects", "ipc", "call", "effects", "ping"],
                              capture_output=True, text=True)
        if proc.returncode == 0 and "pong" in (proc.stdout or ""):
            return True
        time.sleep(0.2)
    return False


def main() -> int:
    global DEV
    ap = argparse.ArgumentParser(description="Install Window Special Effects")
    ap.add_argument("--dev", action="store_true", help="symlink the Quickshell config and effects to this checkout")
    ap.add_argument("--no-hypr", action="store_true", help="do not touch ~/.config/hypr")
    ap.add_argument("--no-service", action="store_true", help="do not install/start the systemd user service")
    ap.add_argument("--no-build", action="store_true", help="skip building the C audio helper")
    ap.add_argument("--no-start", action="store_true", help="do not start the app")
    ap.add_argument("--prefix", help="install prefix (default ~/.local)")
    args = ap.parse_args()
    DEV = args.dev

    global PREFIX, APP_DIR, BIN_DIR
    if args.prefix:
        PREFIX = Path(args.prefix).expanduser()
        APP_DIR = PREFIX / "lib" / "window-effects"
        BIN_DIR = PREFIX / "bin"

    print("Window Special Effects installer")
    print("  project: " + str(ROOT))
    if not shutil.which("qs"):
        print("qs is required (Quickshell). Install it first.", file=sys.stderr)
        return 1
    if not shutil.which("hyprctl"):
        print("warning: hyprctl not found; the overlay will only track the initial window", file=sys.stderr)

    compiled_audio = build_audio(args.no_build)
    qsb = install_qsb()

    step("Compiling effect shaders")
    if qsb:
        proc = run([str(ROOT / "tools" / "compile-shaders.sh")], env=qsb_env(qsb), capture_output=True, text=True)
        if proc.returncode != 0:
            print(proc.stderr or proc.stdout, file=sys.stderr)
            say("shader compilation failed; using the checked-in .qsb files")
        else:
            say("shaders up to date")
    else:
        say("using checked-in .qsb files")

    install_app(compiled_audio)
    ensure_config(False)
    install_qs_config()
    install_service(not args.no_service, not args.no_start)
    install_hypr(not args.no_hypr)

    if args.no_service and not args.no_start and not wait_for_ipc(1.0):
        run(["qs", "-c", "window-effects", "-d"], capture_output=True)

    if not args.no_start:
        step("Waiting for the running overlay")
        if wait_for_ipc():
            say("running")
        else:
            print("  overlay did not answer yet; check 'window-effects doctor'", file=sys.stderr)

    print("\nInstalled.")
    print("  window-effects status")
    print("  window-effects settings")
    print("  SUPER + ALT + W / E / D, SUPER + ALT + 1/2/3, SUPER + ALT + 0")
    print("  effects: " + str(CONFIG_DIR / "effects"))
    return 0


DEV = False

if __name__ == "__main__":
    raise SystemExit(main())
