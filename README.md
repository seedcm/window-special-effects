# window-special-effects · 窗口特效

**为当前获得焦点的窗口画一圈会呼吸的光。**  
Omarchy / Hyprland 0.57+ / Quickshell 0.3.2+ · 纯 GPU 着色器 · 没有粒子进程

![火焰效果](docs/screenshots/fire.jpg)

窗口特效只跟随**焦点窗口**，不铺满全屏：一层贴合窗口的小型 Wayland layer 表面，加上一段随时可替换的 GLSL 着色器。切换窗口时它跟着走，效果关闭、没有焦点窗口或打开设置面板时会完全停下。

## 三种内置效果

| 火焰 Fire | 波纹 Ripple | 明亮 Glow |
| --- | --- | --- |
| 沿窗沿向上舔舐的火焰，按键和低频会助燃。 | 从窗沿扩散的水波，声音越大波纹越密。 | 沿边框流动的冷光扫过，安静但有存在感。 |
| ![火焰](docs/screenshots/fire.jpg) | ![波纹](docs/screenshots/ripple.jpg) | ![明亮](docs/screenshots/glow.jpg) |

## 特性

- **只作用于焦点窗口**：Hyprland Lua 桥把焦点窗口的几何写入运行时状态，Quickshell 用一层小表面贴住它。
- **切换不滑框**：焦点切换时旧框立即隐藏，新窗口稳定后再淡入，看起来像窗口自己点亮；顶栏/侧栏的 reserved 预留区也会从坐标里扣掉，不会整体偏移。
- **特效是 GPU 着色器**：没有逐帧 CPU 粒子，没有截图回读；窗口内部提前 return，只画边框和光晕。
- **三种默认效果**：火焰、波纹、明亮；支持导入自己的 GLSL 效果。
- **位置**：四边、仅顶部/底部/左侧/右侧、上下、左右。
- **四项核心参数**：亮度、清晰度、密集度、透明度；另有边框宽度、光晕范围、速度、帧率、圆角。
- **响应输入**：按键脉冲、麦克风、系统音频（默认输出监听）；低频/中频/高频分别驱动参数。
- **设置面板**：实时预览、效果卡片、滑杆、开关、电平表；改动立即生效并自动保存。
- **快捷键和 CLI**：开关、切换、直选、设置。
- **主题跟随**：读取 Omarchy 当前主题的 foreground / accent 颜色。
- **低占用架构**：关闭特效时 0% CPU；没有焦点窗口时停止渲染；音频助手只在需要时启动。
- **可编辑**：effects 目录里是普通 QML + GLSL，教程在 [docs/effects.md](docs/effects.md)。

![设置面板](docs/screenshots/settings.jpg)

## 系统要求

- Omarchy（或 Hyprland 0.57+ 的 Lua 配置环境）与 Quickshell 0.3.2+
- Qt 6.12、PipeWire/PulseAudio（音频响应需要 libpulse）
- gcc / make（安装时编译一个很小的音频助手）
- 编辑特效时需要 qsb（qt6-shadertools）；install.sh 会尝试自动取用，也可以手动安装

已在 Omarchy / Hyprland 0.57.2 / Quickshell 0.3.2 / Qt 6.12.1 上测试。项目只安装到当前用户目录，不需要 sudo。

## 安装

    git clone https://github.com/seedcm/window-special-effects.git
    cd window-special-effects
    ./install.sh

Gitee 镜像：

    git clone https://gitee.com/seedcm/window-special-effects.git

安装脚本会：

1. 编译 build/wse-audio（音频电平助手）；
2. 把运行文件装到 ~/.local/lib/window-effects；
3. 把命令行工具装到 ~/.local/bin/window-effects；
4. 在 ~/.config/window-effects 里生成默认配置，并安装三个内置特效（不覆盖已有自定义特效）；
5. 把 Quickshell 配置链接到 ~/.config/quickshell/window-effects；
6. 安装并启动 systemd 用户服务 window-effects.service；
7. 安装 Hyprland Lua 桥，并追加 Super+Alt 快捷键（先备份原文件）。

安装后自检：

    window-effects doctor
    window-effects status

选项：

    ./install.sh --dev          # 把 Quickshell 配置和 effects 链接到当前 clone，方便改代码
    ./install.sh --no-service   # 不安装 systemd 服务，手动 qs -c window-effects -d
    ./install.sh --no-hypr      # 不改 ~/.config/hypr
    ./install.sh --no-build     # 跳过音频助手编译
    ./install.sh --no-start     # 安装但不立即启动
    PREFIX=/some/prefix ./install.sh

如果不想用 systemd，也可以直接前台运行：

    qs -c window-effects

## 使用

### 快捷键

| 快捷键 | 作用 |
| --- | --- |
| Super + Alt + W | 开关窗口特效 |
| Super + Alt + E | 切换到下一种效果 |
| Super + Alt + 1 / 2 / 3 | 直接选择火焰 / 波纹 / 明亮 |
| Super + Alt + 0 | 关闭特效 |
| Super + Alt + D | 打开设置面板 |

这些绑定写入 ~/.config/hypr/bindings.lua 的 window-special-effects BEGIN/END 区块，可以自行修改或删除。

### 命令行

    window-effects toggle           # 开关
    window-effects on / off         # 明确开关
    window-effects effect fire      # 选择特效，也支持 next / prev
    window-effects settings         # 打开设置面板
    window-effects status           # 查看状态
    window-effects set brightness 1.2
    window-effects set position top
    window-effects set playback true
    window-effects list-effects
    window-effects reload           # 重启服务并重载特效
    window-effects edit             # 打开特效目录
    window-effects doctor           # 自检

设置键：enabled、effect、position、brightness、clarity、density、opacity、thickness、speed、padding、radius、fps、fullscreen、keyboard、keyGain、mic、playback、audioGain、smoothing。

### 设置面板

![响应与实时预览](docs/screenshots/settings-preview.jpg)

- **特效**：点击左侧卡片切换；设置面板会实时显示当前效果。
- **显示位置**：四边或任意单边/双边。
- **基础**：启用、位置、亮度、清晰度、密集度、透明度。
- **形态**：边框宽度、光晕范围、速度、帧率、圆角（-1 跟随 Hyprland 的 decoration:rounding）、全屏是否显示。
- **响应**：按键脉冲、麦克风、系统音频；三组电平表；按键/音频增益和平滑。
- **实时预览**：一块模拟窗口，滑杆会同时作用到真实窗口和预览。
- Esc 或点击面板外关闭；关闭后焦点回到原来的窗口。
- “重载特效”会重启服务，确保新编译的 .qsb 真正生效。

## 响应输入

- **按键**：Hyprland Lua 的 input.keyboard.key 事件只把一个小计数器写入 $XDG_RUNTIME_DIR/window-effects-key.tick；Quickshell 用 inotify 监听，不启动逐键进程。默认开启，每次按键给特效一个短促脉冲。
- **系统音频**：监听默认输出的 monitor（音乐、视频、游戏），不采集麦克风。默认关闭，开启后才会启动 wse-audio。
- **麦克风**：默认关闭；开启后持续读取默认输入。是否采集由你决定。

音频助手以 16 kHz 单声道读取，计算 RMS 与低/中/高频段，再以 30 Hz 输出一行 JSON；只运行在特效开启且对应开关打开时。实测稳定占用约 0.2% 单核、约 5 MB RSS。

## 写自己的特效

    window-effects new-effect plasma --name "等离子"
    $EDITOR ~/.config/window-effects/effects/plasma/shader.frag
    window-effects compile plasma
    window-effects reload
    window-effects effect plasma

一个特效目录包含：

    ~/.config/window-effects/effects/plasma/
      effect.qml        # 宿主契约 + ShaderEffect
      shader.frag       # GLSL ES 310 源码
      shader.frag.qsb   # 编译产物
      effect.json       # 名称、强调色、描述

effect.qml 需要声明宿主会写入的属性：time、windowPos、windowSize、radius、thickness、brightness、clarity、density、effectOpacity、level、bass、mid、treble、edges、accent、padding、seed。shader.frag 里 Qt 6 要求 std140 的 uniform block，且前两个成员必须是 qt_Matrix 和 qt_Opacity。

完整教程、uniform 说明、SDF 模板和调试方法见 [docs/effects.md](docs/effects.md)。

## 性能

在本机（Intel Core Ultra 7 155H，3072×1920@165，Intel Arc iGPU）用 systemd 服务实测：

| 状态 | CPU（单核百分比） | 说明 |
| --- | --- | --- |
| 特效关闭 | 0.0% | 帧定时器完全停止 |
| 火焰 30 fps | ~2.8% | 0.9 MP 小表面，内部提前 return |
| 火焰 60 fps | ~4.2% | 默认 |
| 音频助手（播放监听） | ~0.2% | 只在开启系统音频/麦克风时存在 |

Quickshell 实例常驻内存约 180 MB（含 QML 运行时；这是独立 Quickshell 进程的基数，不是特效本身）。如果更在意内存，可以把特效合并进 Omarchy shell 插件，见建议清单。

真实 GPU 占用取决于驱动和屏幕分辨率；着色器只画边框，窗口中心大部分像素在采样噪声前就返回了。你可以在设置里把帧率降到 30，或关闭特效。

## 文件位置

    ~/.local/bin/window-effects
    ~/.local/lib/window-effects/          # 运行文件、wse-audio、qsb
    ~/.config/window-effects/config.json  # 配置
    ~/.config/window-effects/effects/     # 可编辑特效
    ~/.config/quickshell/window-effects   # Quickshell 配置链接
    ~/.config/systemd/user/window-effects.service
    ~/.config/hypr/window-effects.lua     # Hyprland Lua 桥
    # 快捷键在 ~/.config/hypr/bindings.lua 的 BEGIN/END 区块

## 故障排查

**完全没有边框**

    window-effects doctor
    hyprctl configerrors
    cat /run/user/1000/window-effects-state.json
    journalctl --user -u window-effects.service -n 50 --no-pager

确认 ~/.config/hypr/hyprland.lua 里有 require("hypr.window-effects")；确认 Hyprland 是 0.57+ 的 Lua 配置；状态文件里应该有当前焦点窗口的 x/y/w/h。

**面板打不开**

    window-effects service restart
    qs -c window-effects ipc call effects ping

**快捷键没反应**

    hyprctl binds -j | grep 窗口特效
    which window-effects
    echo $PATH

快捷键执行的是 window-effects 命令；确保 ~/.local/bin 在 Hyprland 的 PATH 中。也可以直接在终端运行 window-effects toggle 验证。

**系统音频一直为 0**

确认默认输出有声音，pactl info 的 Default Sink 正确；开启系统音频后重启助手（切换开关一次）。麦克风默认关闭是隐私选择。

**全屏游戏里看不到**

layer shell 的 overlay 通常在全屏窗口下面，这是混成器层级，不是 bug。设置里的“全屏窗口也显示”只在部分全屏实现下有效。

**重载特效后仍是旧画面**

shader.frag 修改后必须重新 compile；effect.qml 的结构性修改建议重启服务：

    window-effects compile <id>
    systemctl --user restart window-effects.service

## 卸载

    ./uninstall.sh
    ./uninstall.sh --purge   # 同时删除配置和自定义特效

默认保留 ~/.config/window-effects，方便以后重装。

## 还没做的建议

我把可以继续做的方向列在 [docs/IDEAS.md](docs/IDEAS.md)：顶栏胶囊、按应用自动规则、电池/温度降级、锁屏暂停、可配置快捷键、自适应帧率、鼠标响应、焦点切换动画、特效包市场、可视化编辑器、无障碍等。

**请回复你想优先做的编号（例如 1、2、3、6），我再实现。**

## 许可

MIT。见 [LICENSE](LICENSE)。
