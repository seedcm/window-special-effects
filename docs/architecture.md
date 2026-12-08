# 架构与性能说明

## 总览

    Hyprland 0.57 Lua 配置
      └─ ~/.config/hypr/window-effects.lua
           └─ 写 /run/user/<uid>/window-effects-state.json

    systemd --user
      └─ run-window-effects（检测 NVIDIA，设置 PRIME/EGL 环境）
           └─ qs -c window-effects
                ├─ FileView 监听 state.json / config.json / effects/index.json
                ├─ PanelWindow（一层，贴合焦点窗口）
                │    └─ EffectCanvas -> effect.qml -> shader.frag.qsb
                ├─ SettingsPanel（打开时独占键盘）
                └─ IpcHandler（window-effects CLI）

当前只有一个内置效果：明亮 Glow。没有音频助手，也没有按键监听。

## 为什么用 Hyprland Lua 桥

Quickshell 自带的 Hyprland 模块能收到 activewindow 事件，但新窗口刚映射时 lastIpcObject 可能还没有 at/size；Hyprland 0.57 的 Lua API 可以直接订阅 window.active / window.update_state。

桥接文件：

1. 在焦点、几何、全屏、工作区事件上，把当前焦点窗口的 JSON 写进 tmpfs；
2. 对新窗口做两次延迟刷新（100 ms / 350 ms），解决“事件先于几何”的竞态；
3. 把显示器 reserved（顶栏/侧栏）一并写入状态。

状态文件字段：

    active, address, x, y, w, h,
    monitor, monitorX, monitorY, scale, reserved,
    fullscreen, floating, border, rounding,
    workspace, class, title

写入是覆盖式的（tmpfs，几十字节）；Quickshell 的 FileView 用 inotify 监听，读到 active 但 w/h 为 0 时会再用 hyprctl activewindow 补一次。

## 覆盖层

表面不是全屏 overlay，而是：

    pad       = max(padding, thickness * 2 + 8)
    surfaceX = window.x - screen.x - pad
    surfaceY = window.y - screen.y - pad
    surfaceW = window.w + 2 * pad
    surfaceH = window.h + 2 * pad

再按屏幕边界裁切。Hyprland 的窗口坐标从整个输出算起，而 Quickshell 的顶/左锚点使用“可用区域”（已被 reserved 缩进），所以还要减去 reserved.left / reserved.top；否则有顶栏时整个特效会向下偏移一个栏高。reserved 由桥接文件写入状态。

PanelWindow 的关键属性：

    WlrLayershell.layer: Overlay
    WlrLayershell.keyboardFocus: None
    exclusionMode: Ignore
    exclusiveZone: 0
    mask: Region {}            # 输入完全穿透
    color: transparent

圆角不提供设置：EffectOverlay 直接把 Hyprland 的 decoration:rounding 传给着色器的 uRadius。

## 焦点切换和空闲停帧

- activewindowv2 的窗口地址变化（以及 workspace/focusedmon）会立刻把 effectReveal 置 0 并隐藏 layer 表面；
- 等新窗口几何稳定，再淡入；
- 终端标题变化也会触发 activewindow，但地址没变，因此不再隐藏/重建，避免每秒闪一下和 CPU 抖动；
- 一个可配置的 activityTimer（idleDelay，默认 2.2 秒）会在没有焦点/设置变化后把 recentlyActive 置 false，帧定时器停止，着色器时间冻结，layer 表面保留最后一帧；
- 切换焦点、修改设置或打开设置面板会重新唤醒一个完整空闲周期的动画。
- 设置里的“空闲暂停动画”可以关闭，关闭后持续按 fps 渲染。

没有按键/音频输入，所以动画只在焦点变化、设置变化后的一小段时间内运行。呼吸关闭时，空闲到点后帧定时器停止，待机 CPU 为 0；呼吸开启时保留 8fps 的低速呼吸，空闲 CPU 约 1%。

## 颜色、呼吸、运动和粗边框

- effectColor（#RRGGBB）通过 uAccent 进入着色器；设置面板提供 8 个预设和 HEX 输入。
- randomColor 模式：QML 每 6–13 秒随机生成一个高饱和色，用 1.8 秒 InOutCubic 动画把 animatedColor 过渡到新色；activeColor 在随机模式使用 animatedColor，否则使用手动 effectColor。手动选色会关闭 randomColor 并定格当前动画色。
- motion 通过 uMotion 进入着色器：0 顺时针、1 逆时针、2..5 向左/右/上/下汇聚；逆时针反转角相位，汇聚模式用轴向能量和向目标边移动的波。
- 呼吸使用 uBreathDepth / uBreathSpeed：深度 0 表示关闭，速度控制周期；只调制光晕 alpha 和 halo 半径，不改变表面几何。
- 呼吸开启且空闲时，帧定时器从 30fps 降到 8fps，而不是完全停止；这样仍能看到明暗变化，同时把空闲 CPU 控制在约 1%。
- 边框越粗，覆盖层自动按 max(padding, thickness*2+8) 扩大；避免粗边框被 10px 的 padding 表面裁成硬矩形。
- 着色器用单个高斯 profile 代替扁平 core/line 双层轮廓；粗边框是低 alpha 的宽光晕，而不是实心画框。
- 角频率取整 + 10px 表面 alpha 渐隐，解决左侧 atan 接缝和贴屏硬切。

## 系统接管总开关

设置里的 systemTakeover 是总开关。关闭时所有自动值归零，运行和显示完全使用手动参数；开启后才允许下面的子项生效：

- adaptive：CPU/GPU 自适应。
- randomColor：随机颜色接管。
- brightnessTakeover：按负载接管动画亮度。

只有 systemTakeover && (adaptive || brightnessTakeover) 时，Quickshell 才运行 tools/wse-metrics.py。每 1 秒用 hyprctl 找到焦点窗口 PID，展开进程树后：

- 核心数：统计采样间隔内 utime/stime 有增长的线程，取它们所在的 CPU processor 去重数量；除以系统在线核心数得到 coreRatio。
- CPU 负荷：进程树 tick 增量 / 采样时间，除以单核频率，封顶 100%。
- GPU 负荷：扫描进程树 fdinfo 的 drm-engine-* 累计时间，按采样间隔求忙碌百分比；NVIDIA 专有驱动没有 per-process 计数时，如果进程持有 /dev/nvidia fd，回退到 nvidia-smi 的系统 GPU 利用率。

实际值始终以用户设置为基线：

    effectiveDensity   = density   + (3.0 - density)   * coreRatio
    effectiveSpeed     = speed     + (4.0 - speed)     * cpuRatio
    effectiveBrightness= brightness+ (3.0 - brightness)* gpuRatio

指标每 1 秒更新一次；QML 用 50ms 的指数平滑把三个比例过渡到目标值（时间常数约 0.7 秒），所以 CPU/GPU 突变不会让密度、速度或亮度瞬间跳变。呼吸速度不参与自适应，始终使用手动值。关闭“自适应”后立即改用基础值，指标进程也会停止。

## system-fps-show 联动

Quickshell 通过 FileView 直接监听 runtime/system-fps-show/state.json，不轮询 shell 命令：

- fps.available / fps.value：焦点窗口实时 FPS。
- display.refresh_hz：显示器刷新率，用于展示。
- generated_at：超过 5 秒未更新则视为不可用，保护系数回到 1。
- fps.source：探针或 MangoHud 来源。
- dataMode：focus/global，决定使用哪一组字段，二者互斥。
- 焦点行模式：cpu.process_percent、gpu.process_percent、memory.process_percent，以及焦点 FPS。
- 整机行模式：cpu.system_percent、gpu.system_percent/global_percent、memory.system_percent；整机行没有焦点 FPS。
- 两种模式二选一；温度是设备级读数，两种模式都会使用。

所有映射都必须同时满足 systemTakeover：

| 数据 | 目标参数 | 规则 |
| --- | --- | --- |
| CPU 进程占用 | 速度 | 越高越快，100% 到上限 4.0 |
| GPU 占用（进程优先，否则设备） | 亮度 | 越高越亮，100% 到上限 3.0 |
| CPU/GPU 温度 | 速度/密度/亮度 | 75°C 起线性降载，最多 30–35% |
| 内存系统占用 | 密度 | 80% 起线性压力，最多降低 20% |
| 焦点 FPS | 密度/速度 | 低于目标 FPS 时按比例降低 |
| CPU 核心占用数 | 密度 | 由本地进程采样器统计，因为 fps-show 不暴露已用核心数 |

FPS 目标默认 60，可调 30–240：

    ratio = min(1, fps / fpsTarget)
    densityFactor = 0.55 + 0.45 * ratio
    speedFactor   = 0.70 + 0.30 * ratio

FPS 或 system-fps-show 数据不可用时回退到本地 metrics 或基础值。所有变化经过 0.7 秒平滑。

## 亮度接管子项

brightnessTakeover 必须同时满足 systemTakeover 才生效。它只改变光晕的 uBrightness/着色器亮度，不修改屏幕背光。

- 负载取焦点进程的 max(CPU 负荷, GPU 负荷)。
- 目标亮度 = takeoverMin + (3.0 - takeoverMin) * loadRatio。
- 负荷 100% 时到达动画允许的最高值 3.0。
- 负载经过 0.7 秒平滑；设置里的最低值和当前值实时显示。
- 关闭后回到普通亮度（或自适应 GPU 亮度）。

## 渲染器

~/.local/lib/window-effects/run-window-effects 是启动器，读取 config.json 的 renderer：

- renderer=gpu：检测 nvidia-smi；有 NVIDIA 时设置 PRIME/EGL 环境，使用独显；没有独显或 WINDOW_EFFECTS_GPU=integrated 时使用核显；
- renderer=cpu：设置 LIBGL_ALWAYS_SOFTWARE=1、GALLIUM_DRIVER=llvmpipe、MESA_LOADER_DRIVER_OVERRIDE=llvmpipe 和 Mesa EGL vendor，使用 CPU 软件 OpenGL；ShaderEffect 仍然可用；
- systemd 服务读取可选的 ~/.config/window-effects/gpu.env；要固定核显，写 WINDOW_EFFECTS_GPU=integrated 后重启服务。

本机验证：GPU 模式渲染器为 NVIDIA GeForce RTX 4060；CPU 模式为 Mesa llvmpipe (LLVM 23.1.5)。切换设置后服务会自动重启。

## 左侧接缝

明亮效果的扫光原先使用 atan(q.y, q.x) 的角度乘以密度。密度不是整数时，角度在 ±π（左边缘中点）处会产生一个相位跳变，看起来像左边中间断层。

修复：

- 把角频率取整：lobes = round(1 + density * 2)，保证 cos(lobes * ang) 在 ±π 处周期连续；
- 在 layer 表面四周做 10px 的 alpha 渐隐，避免窗口贴近屏幕边缘时光晕被表面边界硬切。

## 实测

机器：Intel Core Ultra 7 155H，RTX 4060 Laptop，eDP-2 3072×1920@165，Omarchy / Hyprland 0.57.2 / Quickshell 0.3.2 / Qt 6.12.1。

| 场景 | 单核 CPU | 备注 |
| --- | --- | --- |
| 呼吸关闭，空闲停帧 | 0.0% | 最后一帧仍显示 |
| 呼吸开启，空闲 8fps | 约 1.0% | 低速呼吸 |
| 明亮 30 fps（默认，NVIDIA） | 约 1.6% | 全速动画时测量 |
| 自适应指标采样 | 约 0.7% | 1 秒一次，随进程树大小变化 |
| 明亮 60 fps | 视分辨率/驱动 | 设置可调 |

Quickshell 空闲 RSS 约 180–240 MB（打开设置面板后 QML/GPU 缓存会上升）。GPU 模式由 RTX 4060 渲染；CPU 模式由 llvmpipe 渲染，占用明显更高。光晕只画边框带，窗口内部提前 return。

## 安全与隐私

- 只安装到用户目录，不需要 root。
- 没有麦克风、系统音频或按键采集。
- 没有网络请求。
- 自定义特效是 QML，能执行 QML/JS 代码；只放你信任的 effect.qml。

## 兼容性和已知限制

- 依赖 Hyprland 0.57+ 的 Lua 配置 API。
- 依赖 Quickshell 0.3.2+ 的 WlrLayershell / FileView / IpcHandler。
- layer shell 的 overlay 一般位于全屏窗口下面；“全屏窗口也显示”不是所有全屏实现都能穿透。
- 多显示器按屏幕名和全局坐标计算，但主要在单显示器上验证。
- 强制独显会增加功耗；可在 ~/.config/window-effects/gpu.env 里写 WINDOW_EFFECTS_GPU=integrated 并重启服务。
- 编辑 GLSL 需要 qsb；不装 qt6-shadertools 时只能用已经编译好的内置效果。
