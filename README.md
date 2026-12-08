# window-special-effects · 窗口特效

**为当前获得焦点的窗口画一圈流动的冷光。**
Omarchy / Hyprland 0.57+ / Quickshell 0.3.2+ · GPU 着色器 · 空闲低速呼吸 / 停帧

![明亮效果](docs/screenshots/glow.jpg)

只跟随**焦点窗口**：一层贴合窗口的小型 Wayland layer 表面，一段可替换的 GLSL 着色器。默认是“明亮”效果，圆角跟随系统；空闲时降到低速呼吸，关闭呼吸后停帧。

## 特性

- **只作用于焦点窗口**：Hyprland Lua 桥写入窗口几何，Quickshell 用一层小表面贴住。
- **默认独显**：存在 NVIDIA 独显时，启动器默认用 PRIME render offload 跑 Quickshell；可用 WINDOW_EFFECTS_GPU=integrated 切回核显。
- **低占用**：默认 30fps；呼吸关闭时到达空闲时间后停帧（0%）；呼吸开启时空闲以 8fps 低速呼吸（约 1%）。
- **位置**：四边、仅顶部/底部/左侧/右侧、上下、左右；已处理顶栏/侧栏的 reserved 偏移。
- **参数**：亮度、清晰度、密集度、透明度、边框宽度、光晕范围、速度、帧率、全屏显示、空闲暂停。
- **运动**：顺时针 / 逆时针 / 向左 / 向右 / 向上 / 向下。
- **自定义颜色**：8 个预设色、HEX 输入；系统接管下的“随机颜色”子项会约每 6–13 秒平滑切换，手动选色会关闭随机。
- **system-fps-show 联动**：数据源二选一——焦点行（进程 CPU/GPU/内存 + FPS）或整机行（系统 CPU/GPU/内存，无 FPS），二者不能同时启用；分别调节速度、亮度、热降载、密度压力和低帧保护。数据不可用时回退到本地进程采样。
- **呼吸**：可开关，深度和速度可调，只改变光晕强度/范围，不改变窗口几何。
- **自定义空闲时间**：0.5–15 秒可选，到点停帧；呼吸开启时保留低速呼吸。
- **GPU / CPU 渲染**：设置里可切换；GPU 默认独显，CPU 使用 Mesa llvmpipe 软件 OpenGL。
- **运动方向**：顺时针、逆时针，或把亮部向左/右/上/下汇聚。
- **系统接管总开关**：开启后统一管理 CPU/GPU 自适应、温度/内存降载、随机颜色、动画亮度接管和 system-fps-show 的 FPS 保护；数据源可选焦点行或整机行。关闭后全部使用手动颜色、密集度、速度、亮度和呼吸速度。呼吸速度始终使用手动值，不随负载变化。
- **系统圆角**：不再提供圆角设置，直接使用 Hyprland 的 decoration:rounding。
- **设置面板**：左侧固定实时预览，右侧参数滚动；系统接管（CPU/GPU、随机颜色、亮度接管）统一在总开关下。
- **快捷键和 CLI**：Super+Alt+W 开关，D 设置，0 关闭。
- **可编辑**：effects 目录里是普通 QML + GLSL，教程在 [docs/effects.md](docs/effects.md)。

![设置面板](docs/screenshots/settings.jpg)

## 系统要求

- Omarchy（或 Hyprland 0.57+ 的 Lua 配置环境）与 Quickshell 0.3.2+
- Qt 6.12
- 编辑特效时需要 qsb（qt6-shadertools）；install.sh 会尝试自动取用
- 可选：NVIDIA 独显 + 正常工作的 nvidia 驱动；没有独显时自动使用核显

已在 Omarchy / Hyprland 0.57.2 / Quickshell 0.3.2 / Qt 6.12.1 上测试；本机为 Intel Arc + RTX 4060，默认渲染器是 RTX 4060。

## 安装

    git clone https://github.com/seedcm/window-special-effects.git
    cd window-special-effects
    ./install.sh

### 一键编译并安装

不关心细节时，直接运行：

    ./build-install.sh

它会先跑测试、编译着色器，再调用安装脚本，最后执行 doctor 和 status 自检。开发时：

    ./build-install.sh --dev

其他参数：--pull、--skip-tests、--no-verify，以及 install.sh 的 --no-hypr / --no-service / --no-start / --prefix。

安装脚本会：

1. 把运行文件装到 ~/.local/lib/window-effects；
2. 安装 ~/.local/bin/window-effects；
3. 生成默认配置，并安装内置的“明亮”效果（不覆盖已有自定义特效）；
4. 把 Quickshell 配置链接到 ~/.config/quickshell/window-effects；
5. 安装独显启动器 run-window-effects；
6. 安装并启动 systemd 用户服务 window-effects.service；
7. 安装 Hyprland Lua 桥，并追加 Super+Alt 快捷键（先备份原文件）。

安装后自检：

    window-effects doctor
    window-effects status

选项：

    ./install.sh --dev          # 把 Quickshell 配置和 effects 链接到当前 clone
    ./install.sh --no-service   # 不安装 systemd 服务
    ./install.sh --no-hypr      # 不改 ~/.config/hypr
    ./install.sh --no-start     # 安装但不立即启动
    PREFIX=/some/prefix ./install.sh

## 使用

### 快捷键

| 快捷键 | 作用 |
| --- | --- |
| Super + Alt + W | 开关窗口特效 |
| Super + Alt + D | 打开设置面板 |
| Super + Alt + 0 | 关闭特效 |

### 命令行

    window-effects toggle           # 开关
    window-effects on / off         # 明确开关
    window-effects settings         # 打开设置面板
    window-effects status           # 查看状态
    window-effects set brightness 1.2
    window-effects set position top
    window-effects set fps 30
    window-effects set color "#8be7ff"
    window-effects set breathing true
    window-effects set breathDepth 0.35
    window-effects set breathSpeed 1.0
    window-effects set idleDelay 2.2
    window-effects set renderer gpu
    window-effects set motion ccw
    window-effects set idlePause true
    window-effects list-effects
    window-effects reload           # 重启服务，重载编译后的 .qsb
    window-effects edit             # 打开特效目录
    window-effects doctor           # 自检

设置键：enabled、effect、position、brightness、clarity、density、opacity、color、randomColor、breathing、breathDepth、breathSpeed、idleDelay、renderer、motion、adaptive、systemTakeover、brightnessTakeover、fpsFollow、fpsTarget、dataMode、takeoverMin、thickness、speed、padding、fps、fullscreen、idlePause。

### 设置面板

![设置面板](docs/screenshots/settings.jpg)

![系统接管读数](docs/screenshots/settings-adaptive.jpg)

- **基础**：启用、位置、亮度、清晰度、密集度、透明度。
- **颜色**：8 个预设色块、HEX 输入和随机颜色模式。随机模式启动后由应用接管，颜色平滑过渡；手动选色会关闭随机。
- **形态**：边框宽度、光晕范围、速度、帧率、全屏显示、空闲暂停。
- **呼吸**：开关、深度、速度。
- **空闲暂停时间**：0.5–15 秒；到点停帧，切换焦点或修改设置时恢复；呼吸开启时保留 8fps 低速呼吸。
- **运动**：顺时针、逆时针、向左、向右、向上、向下；后四项把亮部向对应边汇聚。
- **系统接管**：总开关下先选择“焦点行 / 整机行”数据源（二选一），再包含“跟随 CPU/GPU 负载”“随机颜色”“按负载接管动画亮度”“跟随 FPS”子项；关闭总开关后子项失效，全部使用手动参数。
  - 跟随 CPU/GPU：核心数→密集度，CPU→速度，GPU→亮度。
  - 随机颜色：启动后接管颜色并平滑切换；手动选色会关闭该子项。
  - 亮度接管：CPU/GPU 最大负荷驱动动画亮度，最低值可调，上限 3.0。
  - FPS 保护：读取 system-fps-show 的焦点 FPS，低于目标时按比例降低密度/速度。
  - 温度和内存：CPU/GPU 超过 75°C 后逐步降载；内存超过 80% 后降低密度压力。
- **渲染器**：GPU / CPU；切换后自动重启服务。GPU 默认独显，CPU 使用 Mesa llvmpipe。
- 圆角不提供开关，始终跟随系统的 decoration:rounding。
- 边框变粗时，覆盖层会自动扩大，避免粗边框被表面边界硬切。

## 独显与渲染器

启动器会检测 nvidia-smi；存在 NVIDIA GPU 时默认设置：

    __NV_PRIME_RENDER_OFFLOAD=1
    __GLX_VENDOR_LIBRARY_NAME=nvidia
    __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
    __VK_LAYER_NV_optimus=NVIDIA_only

强制使用核显：写入环境文件并重启服务。

    echo WINDOW_EFFECTS_GPU=integrated > ~/.config/window-effects/gpu.env
    systemctl --user restart window-effects.service

查看当前渲染器：

    QSG_INFO=1 qs -c window-effects 2>&1 | grep -i 'OpenGL VENDOR'

CPU 渲染（Mesa llvmpipe，ShaderEffect 仍然有效，但占用更高）：

    window-effects set renderer cpu

切回 GPU：

    window-effects set renderer gpu

## 性能

本机：Intel Core Ultra 7 155H，RTX 4060 Laptop，3072×1920@165。

| 状态 | 单核 CPU |
| --- | --- |
| 呼吸关闭，空闲停帧（最后一帧仍显示） | 0.0% |
| 呼吸开启，空闲 8fps | 约 1.0% |
| 明亮 30fps（默认，NVIDIA） | 约 1.6% |
| CPU 渲染（llvmpipe） | 明显更高，按需选择 |
| 自适应指标采样（1s） | 约 0.7% | 单核百分比，随进程树大小变化 |

Quickshell 空闲 RSS 约 180–240MB（打开设置后 QML/GPU 缓存会上升）。默认 30fps；空闲时间默认 2.2 秒。想持续全速动画，关闭设置里的“空闲暂停动画”：

    window-effects set idlePause false

关闭呼吸可以获得完全 0% 的空闲帧：

    window-effects set breathing false

## 写自己的特效

    window-effects new-effect plasma --name "等离子"
    $EDITOR ~/.config/window-effects/effects/plasma/shader.frag
    window-effects compile plasma
    window-effects reload

一个特效目录包含 effect.qml、shader.frag、shader.frag.qsb、effect.json。effect.qml 声明宿主属性，shader.frag 使用 Qt 6 的 std140 uniform block，前两个成员必须是 qt_Matrix 和 qt_Opacity。

完整教程、uniform 说明和 SDF 模板见 [docs/effects.md](docs/effects.md)。

## 故障排查

**看不到边框**

    window-effects doctor
    hyprctl configerrors
    cat /run/user/1000/window-effects-state.json
    journalctl --user -u window-effects.service -n 50 --no-pager

确认 ~/.config/hypr/hyprland.lua 里有 require("hypr.window-effects")，Hyprland 是 0.57+ 的 Lua 配置。

**想切回核显**

    echo WINDOW_EFFECTS_GPU=integrated > ~/.config/window-effects/gpu.env
    systemctl --user restart window-effects.service

**想让它持续动画**

    window-effects set idlePause false

**修改着色器后没变化**

    window-effects compile glow
    window-effects reload

reload 会重启服务，避免 Qt 按 URL 缓存旧的 .qsb。

## 卸载

    ./uninstall.sh
    ./uninstall.sh --purge

默认保留 ~/.config/window-effects。

## 建议

后续方向见 [docs/IDEAS.md](docs/IDEAS.md)：顶栏胶囊、按应用规则、电池/温度降级、锁屏暂停、可配置快捷键、鼠标响应、焦点转场、特效包、可视化编辑器、无障碍、合并进 Omarchy shell 插件。

## 许可

MIT。见 [LICENSE](LICENSE)。
