#!/usr/bin/env bash
# Compile every effects/<id>/shader.frag into shader.frag.qsb.
set -eo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EFFECTS="$1"
if [ -z "$EFFECTS" ]; then EFFECTS="$ROOT/effects"; fi
find "$EFFECTS" -mindepth 2 -maxdepth 2 -name shader.frag -print0 | while IFS= read -r -d '' frag; do
  echo "  qsb $frag"
  "$ROOT/tools/qsb.sh" --qt6 -o "$frag.qsb" "$frag"
done
