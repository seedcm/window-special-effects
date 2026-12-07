#!/usr/bin/env bash
# Launch Quickshell on the discrete NVIDIA GPU when one is present.
# Set WINDOW_EFFECTS_GPU=integrated to keep it on the integrated GPU.
set -eo pipefail

if [ "$WINDOW_EFFECTS_GPU" != "integrated" ] && command -v nvidia-smi >/dev/null 2>&1; then
  if nvidia-smi -L 2>/dev/null | grep -q '^GPU '; then
    export __NV_PRIME_RENDER_OFFLOAD=1
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
    export __VK_LAYER_NV_optimus=NVIDIA_only
    if [ -r /usr/share/glvnd/egl_vendor.d/10_nvidia.json ]; then
      export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
    fi
  fi
fi

exec qs "$@"
