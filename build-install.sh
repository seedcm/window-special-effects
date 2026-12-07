#!/usr/bin/env bash
# One-command build + install + verification.
# Extra install.sh flags can be passed through, e.g. --dev or --no-start.
set -euo pipefail
cd "$(dirname "$0")"

PULL=0
SKIP_TESTS=0
NO_VERIFY=0
INSTALL_ARGS=()

usage() {
  cat <<'EOF'
Usage: ./build-install.sh [options] [install.sh options]

Options:
  --pull          git pull --ff-only before building (clean tree only)
  --skip-tests    skip the Python tests
  --no-verify     skip the post-install doctor/status check
  --help          show this help

Passed through to install.sh:
  --dev --no-hypr --no-service --no-start --prefix DIR
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --pull) PULL=1 ;;
    --skip-tests) SKIP_TESTS=1 ;;
    --no-verify) NO_VERIFY=1 ;;
    -h|--help) usage; exit 0 ;;
    --dev|--no-hypr|--no-service|--no-start)
      INSTALL_ARGS+=("$1")
      if [ "$1" = "--no-start" ]; then NO_VERIFY=1; fi
      ;;
    --prefix)
      shift
      if [ $# -eq 0 ]; then echo "error: --prefix needs a directory" >&2; exit 2; fi
      INSTALL_ARGS+=(--prefix "$1")
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

for cmd in qs python3 make; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "error: $cmd is required" >&2
    exit 1
  fi
done

if [ "$PULL" = 1 ]; then
  if [ -n "$(git status --porcelain)" ]; then
    echo "error: working tree is dirty; commit or stash before --pull" >&2
    exit 1
  fi
  echo "==> Updating from origin"
  git pull --ff-only
fi

if [ "$SKIP_TESTS" = 0 ]; then
  echo "==> Running tests"
  python3 -m unittest discover -s tests
fi

if ./tools/qsb.sh --version >/dev/null 2>&1; then
  echo "==> Compiling shaders"
  make shaders
else
  echo "==> qsb not available yet; install.sh will fetch/bundle it and compile"
fi

echo "==> Installing"
./install.sh "${INSTALL_ARGS[@]}"

if [ "$NO_VERIFY" = 0 ]; then
  echo "==> Verifying"
  window-effects doctor
  window-effects status | head -n 8
fi

echo "Done."
