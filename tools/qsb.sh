#!/usr/bin/env bash
# Run qsb from PATH, the app install, or the project's .tools directory.
set -eo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if command -v qsb >/dev/null 2>&1; then
  exec qsb "$@"
fi
for base in "$WINDOW_EFFECTS_QSB_DIR" "$HOME/.local/lib/window-effects/qsb" "$ROOT/.tools/qsb"; do
  if [ -z "$base" ]; then continue; fi
  if [ -x "$base/qsb" ]; then
    if [ -d "$base/lib" ]; then
      if [ -n "$LD_LIBRARY_PATH" ]; then
        export LD_LIBRARY_PATH="$base/lib:$LD_LIBRARY_PATH"
      else
        export LD_LIBRARY_PATH="$base/lib"
      fi
    fi
    exec "$base/qsb" "$@"
  fi
done
echo "window-effects: qsb not found. Install qt6-shadertools, or run ./install.sh." >&2
exit 127
