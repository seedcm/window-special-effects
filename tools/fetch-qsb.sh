#!/usr/bin/env bash
# Fetch qsb + libQt6ShaderTools from the Arch package cache/mirror, without root.
# Used only for editing shaders; built-in effects already ship compiled.
set -eo pipefail
DEST="$1"
if [ -z "$DEST" ]; then DEST="$HOME/.local/lib/window-effects/qsb"; fi
if [ -x "$DEST/qsb" ]; then
  exit 0
fi
command -v pacman >/dev/null 2>&1 || { echo "window-effects: pacman not found; install qt6-shadertools manually" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "window-effects: curl not found" >&2; exit 1; }
if ! command -v bsdtar >/dev/null 2>&1 && ! command -v tar >/dev/null 2>&1; then
  echo "window-effects: need bsdtar or tar" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
url=$(pacman -Sp qt6-shadertools 2>/dev/null | head -1 || true)
if [ -z "$url" ]; then
  echo "window-effects: cannot resolve qt6-shadertools package" >&2
  exit 1
fi
pkg="$tmp/qt6-shadertools.pkg.tar.zst"
case "$url" in
  file://*)
    path=$(printf '%s' "$url" | sed 's|^file://||')
    cp "$path" "$pkg"
    ;;
  *)
    curl -L --fail --max-time 120 -o "$pkg" "$url"
    ;;
esac
mkdir -p "$tmp/root"
if command -v bsdtar >/dev/null 2>&1; then
  bsdtar -xf "$pkg" -C "$tmp/root"
else
  tar --zstd -xf "$pkg" -C "$tmp/root"
fi
mkdir -p "$DEST/lib"
cp "$tmp/root/usr/lib/qt6/bin/qsb" "$DEST/qsb"
cp -a "$tmp/root"/usr/lib/libQt6ShaderTools.so* "$DEST/lib/"
chmod +x "$DEST/qsb"
echo "window-effects: qsb installed in $DEST"
