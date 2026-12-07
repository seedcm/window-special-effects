#!/usr/bin/env bash
# Launch Quickshell on the renderer selected in config.json.
# renderer=gpu  -> NVIDIA PRIME when available, otherwise the integrated GPU
# renderer=cpu  -> Mesa llvmpipe (software OpenGL; ShaderEffect still works)
# WINDOW_EFFECTS_GPU=integrated forces the GPU path onto the integrated GPU.
set -eo pipefail

renderer="gpu"
if command -v python3 >/dev/null 2>&1; then
  renderer=$(python3 -c 'import json,os; p=os.path.expanduser("~/.config/window-effects/config.json"); print(json.load(open(p)).get("renderer","gpu"))' 2>/dev/null || echo gpu)
fi

if [ "$renderer" = "cpu" ]; then
  export LIBGL_ALWAYS_SOFTWARE=1
  export GALLIUM_DRIVER=llvmpipe
  export MESA_LOADER_DRIVER_OVERRIDE=llvmpipe
  export __GLX_VENDOR_LIBRARY_NAME=mesa
  if [ -r /usr/share/glvnd/egl_vendor.d/50_mesa.json ]; then
    export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
  fi
elif [ "$WINDOW_EFFECTS_GPU" != "integrated" ] && command -v nvidia-smi >/dev/null 2>&1; then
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
