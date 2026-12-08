#!/usr/bin/env python3
"""Small stdin-driven brightnessctl controller.

The QML side writes lines like "set 42". On EOF, SIGTERM or SIGINT the helper
restores the brightness that was active when it started.
"""
import json
import signal
import subprocess
import sys


def run(*args):
    return subprocess.run(["brightnessctl", *args], capture_output=True, text=True)


def query():
    proc = run("-m")
    if proc.returncode != 0:
        raise RuntimeError((proc.stderr or proc.stdout or "brightnessctl failed").strip())
    line = next((x for x in proc.stdout.splitlines() if x.strip()), "")
    fields = line.split(",")
    if len(fields) < 5:
        raise ValueError("cannot parse brightnessctl -m: " + line)
    return {
        "device": fields[0],
        "current": int(fields[2]),
        "percent": int(fields[3].rstrip("%")),
        "max": int(fields[4]),
    }


def main():
    try:
        info = query()
    except Exception as exc:
        print(json.dumps({"ready": False, "error": str(exc)}), flush=True)
        return 1

    original = info["current"]
    device = info["device"]
    print(json.dumps({"ready": True, **info}), flush=True)

    def stop(_signum, _frame):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    try:
        for line in sys.stdin:
            parts = line.strip().split()
            if not parts:
                continue
            if parts[0] in ("quit", "restore"):
                break
            if parts[0] == "set" and len(parts) >= 2:
                try:
                    percent = max(0, min(100, int(parts[1])))
                    proc = run("-d", device, "set", str(percent) + "%")
                    if proc.returncode != 0:
                        print(json.dumps({"ok": False, "error": (proc.stderr or proc.stdout).strip()}), flush=True)
                    else:
                        print(json.dumps({"ok": True, "percent": percent}), flush=True)
                except Exception as exc:
                    print(json.dumps({"ok": False, "error": str(exc)}), flush=True)
    except SystemExit:
        pass
    finally:
        try:
            run("-d", device, "set", str(original))
        except Exception:
            pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
