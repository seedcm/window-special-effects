# 架构与性能说明

## 总览

    Hyprland 0.57 Lua 配置
      └─ ~/.config/hypr/window-effects.lua
           ├─ hl.on("window.active" / "window.update_state" / ...)
           ├─ 写 /run/user/<uid>/window-effects-state.json
           └─ 写 /run/user/<uid>/window-effects-key.tick

    systemd --user
      └─ qs -c window-effects
           ├─ FileView 监听 state.json / config.json / effects/index.json / key.tick
           ├─ PanelWindow（一层，贴合焦点窗口）
           │    └─ EffectCanvas -> effect.qml -> shader.frag.qsb
           ├─ SettingsPanel（全屏 layer，打开时独占键盘）
           ├─ Reactive（按键脉冲 + 音频电平平滑）
           └─ IpcHandler（window-effects CLI 调用）

    wse-audio（只在需要时启动）
      └─ 两条 libpulse 录音流（默认输入 / 默认输出 monitor）-> 30 Hz JSON

## 为什么用 Hyprland Lua 桥

Quickshell 自带的 Hyprland 模块能收到 activewindow 事件，但新窗口刚映射时 lastIpcObject 可能还没有 at/size；而 Hyprland 0.57 的 Lua API 可以直接订阅 window.active / window.update_state，并且和输入事件在同一个合成器进程里。

桥接文件只做三件事：

1. 在焦点/几何/全屏/工作区事件上，把当前焦点窗口的 JSON 写进 tmpfs；
2. 对新窗口做两次延迟刷新（100 ms / 350 ms），解决“事件先于几何”的竞态；
3. 在 input.keyboard.key 上递增一个 12 位计数器并 flush，作为按键脉冲。

状态文件字段：

    active, address, x, y, w, h,
    monitor, monitorX, monitorY, scale,
    fullscreen, floating, border, rounding,
    workspace, class, title

写入是覆盖式的（tmpfs，几十字节）；Quickshell 的 FileView 用 inotify 监听，读到 active 但 w/h 为 0 时会自己再用 hyprctl activewindow 补一次，防止桥接文件正好在窗口过渡期写入。

## 为什么只开一层小表面

效果表面不是全屏 overlay，而是：

    surfaceX = window.x - screen.x - padding
    surfaceY = window.y - screen.y - padding
    surfaceW = window.w + 2 * padding
    surfaceH = window.h + 2 * padding

再按屏幕边界裁切。窗口靠近屏幕边缘时，表面会缩小，着色器里的 uWinPos 会相应平移；窗口中心仍然透明。

Hyprland 的窗口坐标是相对整个输出的，而 Quickshell 的 layer surface 顶/左锚点使用“可用区域”（已被顶栏/侧栏 reserved 缩进）。所以把 Geometry 交给 layer shell 之前，要再减去 reserved.left / reserved.top；否则有顶栏时整个特效会向下偏移一个栏高。桥接文件把 reserved 写进状态，偏移计算在 EffectOverlay 里完成。

PanelWindow 的关键属性：

    WlrLayershell.layer: Overlay
    WlrLayershell.keyboardFocus: None
    exclusionMode: Ignore      # 不把顶栏的 exclusive zone 算进位置
    exclusiveZone: 0
    mask: Region {}            # 输入完全穿透
    color: transparent

所有效果共用一个 EffectCanvas；切换窗口时只更新 PanelWindow 的 margins/size 和传给着色器的 uWinPos/uWinSize，不重建表面。窗口内部在噪声采样前提前 return，因此大部分像素只做一次 SDF 计算。

焦点切换时不会让旧框滑到新窗口：Hyprland 的 activewindow 事件一到就把 effectReveal 置 0 并隐藏 layer 表面，等几何在新窗口稳定后再用 180 ms 淡入。窗口自身移动/缩放时不隐藏，效果保持贴附。

## 效果加载

effects/index.json 是目录清单；每个 effect 目录里是：

    effect.qml       # 声明宿主属性 + ShaderEffect
    shader.frag      # GLSL ES 310
    shader.frag.qsb  # qsb --qt6 的产物

EffectCanvas 用 Loader 加载 effect.qml，并用一组 Binding 把 time/windowPos/... 映射到根 Item 的属性；effect.qml 再把这些值传给 ShaderEffect 的 uniform。切换效果就是换 Loader.source；重载就是清空 source 再装回去，让 ShaderEffect 重新读 .qsb。

Qt 6 的 ShaderEffect 只接受 qsb；GLSL 源码不是运行时加载的。构建时/安装时用 qsb 编译，详情见 docs/effects.md。

## 响应与平滑

按键：

- Hyprland 每次 input.keyboard.key 把计数器写进 key.tick；
- Quickshell 的 FileView 收到 fileChanged 后调用 Reactive.keyPulse()；
- keyLevel 立即抬升，再按 exp(-dt * 3.2) 衰减；
- 默认 keyGain 0.8，一次按键约 0.3 的瞬时 level。

音频：

- wse-audio 以 16 kHz、单声道、float32 读取 320 帧一块；
- 一阶低通/带通拆分低频（<180 Hz）、中频、高频（>2 kHz），每块算 RMS；
- tanh 归一化，快速起音、缓慢释放，30 Hz 输出一行 JSON；
- Quickshell 用 SplitParser 读取，再做一层可调的 attack/release 平滑；
- 只有 mic 或 playback 开关打开时进程才存在；两者都关时 Process 停止，助手退出。

设置面板打开时，真实特效表面隐藏，但帧定时器继续跑，给预览和电平表供时间。

## 定时器与省电

- 帧定时器只在“特效可见”或“设置面板打开”时运行；特效关闭、没有焦点窗口、打开设置时停止。
- 定时器间隔由 settings 的 fps（24–144）决定，默认 60。
- 关闭特效时 CPU 实测 0.0%；没有焦点窗口时同样不渲染。
- 没有使用 CPU 粒子、截图回读、视频解码或逐帧文件 IO。

## 实测

机器：Intel Core Ultra 7 155H，Intel Arc iGPU，eDP-2 3072×1920@165，Omarchy / Hyprland 0.57.2 / Quickshell 0.3.2 / Qt 6.12.1。

| 场景 | 单核 CPU | 备注 |
| --- | --- | --- |
| 特效关闭 | 0.0% | 定时器停止 |
| 火焰 30 fps | 约 2.8% | 0.9 MP 表面 |
| 火焰 60 fps | 约 4.2% | 默认 |
| wse-audio 播放监听 | 约 0.2% | 稳定态，约 5 MB RSS |

Quickshell 实例 RSS 约 180 MB。这个数字主要是 Quickshell/QML 运行时和设置面板的 QML 对象，不是着色器像素；如果合并进 Omarchy shell 插件，可以省掉整个独立进程的基数，见 docs/IDEAS.md。

CPU 百分比是单核百分比；屏幕分辨率、缩放、驱动和合成器版本都会影响数字。想更省电就把 fps 调到 30，或者关闭系统音频监听。

## 安全与隐私

- 只安装到用户目录，不需要 root。
- 系统音频监听读取默认输出的 monitor，不读取麦克风；麦克风默认关闭，开启后才会创建录音流。
- 没有网络请求，没有上传。
- 自定义特效是 QML，能执行任意 QML/JS 代码；只放你信任的 effect.qml。
- 设置面板打开时独占键盘（Esc 关闭），关闭后把焦点还给原来的窗口。

## 兼容性和已知限制

- 依赖 Hyprland 0.57+ 的 Lua 配置 API（hl.on、hl.get_active_window、hl.timer）。旧版 Hyprland 不支持。
- 依赖 Quickshell 0.3.2+ 的 WlrLayershell / FileView / IpcHandler。
- layer shell 的 overlay 一般位于全屏窗口下面；“全屏窗口也显示”不是所有全屏实现都能穿透。
- 当前主要在一台单显示器机器上验证；多显示器按屏幕名和全局坐标计算，理论上可用，但需要实机确认。
- 窗口拖动/缩放的逐帧几何依赖 Hyprland 的 window.update_state 事件；如果没有该事件，会退回到焦点事件时的几何。
- 编辑 GLSL 需要 qsb；不装 qt6-shadertools 时只能用已经编译好的三个内置效果。
