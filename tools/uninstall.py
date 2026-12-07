#!/usr/bin/env python3
"""Remove Window Special Effects for the current user."""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
PREFIX = Path(os.environ.get("PREFIX", HOME / ".local")).expanduser()
APP_DIR = Path(os.environ.get("WINDOW_EFFECTS_HOME", PREFIX / "lib" / "window-effects"))
BIN_DIR = PREFIX / "bin"
CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")).expanduser()
CONFIG_DIR = Path(os.environ.get("WINDOW_EFFECTS_CONFIG_DIR", CONFIG_HOME / "window-effects"))
QS_CONFIG = CONFIG_HOME / "quickshell" / "window-effects"
SYSTEMD_DIR = CONFIG_HOME / "systemd" / "user"
UNIT = SYSTEMD_DIR / "window-effects.service"


def main() -> int:
    ap = argparse.ArgumentParser(description="Uninstall Window Special Effects")
    ap.add_argument("--purge", action="store_true", help="also delete config and user effects")
    ap.add_argument("--no-hypr", action="store_true", help="leave ~/.config/hypr alone")
    args = ap.parse_args()

    print("Window Special Effects uninstaller")
    if UNIT.exists():
        subprocess.run(["systemctl", "--user", "disable", "--now", "window-effects.service"],
                       capture_output=True)
        UNIT.unlink()
        subprocess.run(["systemctl", "--user", "daemon-reload"], capture_output=True)
        print("  removed systemd unit")
    else:
        subprocess.run(["qs", "-c", "window-effects", "kill"], capture_output=True)
        print("  stopped qs instance (if any)")

    if QS_CONFIG.is_symlink():
        target = Path(os.readlink(QS_CONFIG))
        if str(target).startswith(str(APP_DIR)) or str(target).startswith(str(ROOT)):
            QS_CONFIG.unlink()
            print("  removed Quickshell config link")
    elif QS_CONFIG.is_dir() and (QS_CONFIG / "shell.qml").exists():
        # A copied dev config: leave it unless it is clearly ours and empty of user edits.
        print("  leaving " + str(QS_CONFIG) + " (not a symlink)")

    if APP_DIR.exists():
        shutil.rmtree(APP_DIR)
        print("  removed " + str(APP_DIR))

    cli = BIN_DIR / "window-effects"
    if cli.exists() or cli.is_symlink():
        cli.unlink()
        print("  removed " + str(cli))

    if not args.no_hypr:
        subprocess.run([sys.executable, str(ROOT / "tools" / "install-hypr.py"),
                        "--remove", "--bridge", str(ROOT / "hypr" / "window-effects.lua"),
                        "--shortcuts", str(ROOT / "hypr" / "shortcuts.lua")])
    else:
        print("  left ~/.config/hypr alone")

    if args.purge and CONFIG_DIR.exists():
        shutil.rmtree(CONFIG_DIR)
        print("  removed " + str(CONFIG_DIR))
    else:
        print("  kept " + str(CONFIG_DIR) + " (use --purge to delete)")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
